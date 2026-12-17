import AppIntents
import SwiftUI
import WidgetKit

enum Load: Equatable { case ok(DayStats), locked, offline }

struct StatsEntry: TimelineEntry {
    let date: Date
    let load: Load
    var stale = false
}

enum Store {
    private static let cacheKey = "last-stats"
    static var riyadh: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Asia/Riyadh")!; return c }()

    static func decode(_ d: Data) -> DayStats? {
        let j = JSONDecoder()
        j.dateDecodingStrategy = .iso8601
        return try? j.decode(DayStats.self, from: d)
    }

    static var cached: DayStats? { UserDefaults.standard.data(forKey: cacheKey).flatMap(decode) }

    static func fetch() async -> Load {
        guard let token = KhVault.get("token"), let base = KhVault.get("url"), let key = KhVault.get("key"), let url = URL(string: base + "/rest/v1/rpc/khafet_widget_stats") else {
            UserDefaults.standard.removeObject(forKey: cacheKey)
            return .locked
        }
        var r = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        r.httpMethod = "POST"
        r.setValue(key, forHTTPHeaderField: "apikey")
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.httpBody = try? JSONEncoder().encode(["p_token": token])
        if let (d, resp) = try? await URLSession.shared.data(for: r), (resp as? HTTPURLResponse)?.statusCode == 200 {
            if let s = decode(d) {
                UserDefaults.standard.set(d, forKey: cacheKey)
                return .ok(s)
            }
            // الخادم رفض الرمز: التطبيق يطلع رمزًا جديدًا أول ما يفتحه المالك
            if let o = try? JSONSerialization.jsonObject(with: d) as? [String: Any], o["error"] as? String == "auth" {
                KhVault.set("token", nil)
                UserDefaults.standard.removeObject(forKey: cacheKey)
                return .locked
            }
        }
        if let c = cached { return .ok(c) }
        return .offline
    }
}

struct Provider: TimelineProvider {
    static let sample = DayStats(income: 1019, profit: 920, invoicesTotal: 7, invoicesSent: 6, invoicesPaid: 4, invoicesSentUnpaid: 2, bookingsTomorrow: 4, openComplaints: 0, updatedAt: Date())

    func placeholder(in context: Context) -> StatsEntry { StatsEntry(date: Date(), load: .ok(Self.sample)) }

    func getSnapshot(in context: Context, completion: @escaping (StatsEntry) -> Void) {
        if context.isPreview { completion(StatsEntry(date: Date(), load: .ok(Store.cached ?? Self.sample))); return }
        Task { completion(StatsEntry(date: Date(), load: await Store.fetch())) }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StatsEntry>) -> Void) {
        Task {
            let load = await Store.fetch(), now = Date()
            var entries = [StatsEntry(date: now, load: load)]
            if case .ok(let s) = load {
                let old = s.updatedAt.addingTimeInterval(3 * 3600)
                if old <= now { entries[0].stale = true } else { entries.append(StatsEntry(date: old, load: load, stale: true)) }
            }
            // كل نصف ساعة، وبعد منتصف الليل بتوقيت الرياض مباشرة حتى يبدأ اليوم الجديد
            let midnight = Store.riyadh.date(byAdding: .day, value: 1, to: Store.riyadh.startOfDay(for: now))!.addingTimeInterval(30)
            completion(Timeline(entries: entries, policy: .after(min(now.addingTimeInterval(1800), midnight))))
        }
    }
}

struct KhafetWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: StatsEntry
    private let complaints = URL(string: "khafetpartners://complaints")!

    var body: some View {
        Group {
            switch entry.load {
            case .locked: LockBody()
            case .offline: WaitBody()
            case .ok(let s):
                if family == .systemSmall {
                    SmallBody(s: s, stale: entry.stale) {
                        Button(intent: OpenComplaintsIntent()) { ComplaintsPill(count: s.openComplaints, height: 30, size: 16) }.buttonStyle(.plain)
                    }
                } else {
                    MediumBody(s: s, stale: entry.stale) {
                        Link(destination: complaints) { ComplaintsPill(count: s.openComplaints, height: 36, size: 20) }
                    }
                }
            }
        }
        .environment(\.colorScheme, .dark)
        .widgetURL(URL(string: "khafetpartners://today"))
        .containerBackground(Ink.bg, for: .widget)
    }
}

@main
struct KhafetWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "KhafetOwnerDay", provider: Provider()) { KhafetWidgetView(entry: $0) }
            .configurationDisplayName("أرقام اليوم")
            .description("الدخل والفواتير والشكاوى")
            .supportedFamilies([.systemSmall, .systemMedium])
    }
}
