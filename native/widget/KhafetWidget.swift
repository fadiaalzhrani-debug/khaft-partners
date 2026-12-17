import AppIntents
import SwiftUI
import WidgetKit

enum Load: Equatable { case ok(DayStats), locked, offline }

struct StatsEntry: TimelineEntry {
    let date: Date
    let load: Load
    var stale = false
    var back = 0
}

enum Store {
    private static let cacheKey = "last-stats", cacheAt = "last-at"
    static var riyadh: Calendar = { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Asia/Riyadh")!; return c }()

    static func decode(_ d: Data) -> DayStats? {
        let j = JSONDecoder()
        j.dateDecodingStrategy = .iso8601
        return try? j.decode(DayStats.self, from: d)
    }

    static var cached: DayStats? { UserDefaults.standard.data(forKey: cacheKey).flatMap(decode) }

    /// ضغطة سهم: الأيام محفوظة من آخر تحديث، فتطلع فورًا بلا شبكة
    static var fresh: DayStats? {
        let age = Date().timeIntervalSince1970 - UserDefaults.standard.double(forKey: cacheAt)
        return DayPick.until != nil && age >= 0 && age < 300 && KhVault.get("token") != nil ? cached : nil
    }

    static func fetch() async -> Load {
        guard let token = KhVault.get("token"), let base = KhVault.get("url"), let key = KhVault.get("key"), let url = URL(string: base + "/rest/v1/rpc/khafet_widget_stats") else {
            UserDefaults.standard.removeObject(forKey: cacheKey)
            return .locked
        }
        var r = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 15)
        r.httpMethod = "POST"
        r.setValue(key, forHTTPHeaderField: "apikey")
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.httpBody = try? JSONSerialization.data(withJSONObject: ["p_token": token, "p_days": 14] as [String: Any])
        if let (d, resp) = try? await URLSession.shared.data(for: r), (resp as? HTTPURLResponse)?.statusCode == 200 {
            if let s = decode(d) {
                UserDefaults.standard.set(d, forKey: cacheKey)
                UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: cacheAt)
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
    static let sample = DayStats(income: 1019, paid: 763, profit: 920, invoicesTotal: 7, invoicesSent: 6, invoicesPaid: 4, invoicesSentUnpaid: 2, bookingsAhead: 4, openComplaints: 0, updatedAt: Date(), day: "2026-12-16")

    func placeholder(in context: Context) -> StatsEntry { StatsEntry(date: Date(), load: .ok(Self.sample)) }

    func getSnapshot(in context: Context, completion: @escaping (StatsEntry) -> Void) {
        if context.isPreview { completion(StatsEntry(date: Date(), load: .ok(Store.cached ?? Self.sample))); return }
        Task { completion(StatsEntry(date: Date(), load: await Store.fetch())) }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<StatsEntry>) -> Void) {
        Task {
            let load: Load
            if let s = Store.fresh { load = .ok(s) } else { load = await Store.fetch() }
            let now = Date()
            var entries = [StatsEntry(date: now, load: load)]
            if case .ok(let s) = load {
                // يوم سابق: يبقى عشر دقايق ثم يرجع لليوم لحاله
                let back = DayPick.back(in: s)
                if back > 0, let end = DayPick.until {
                    entries[0].back = back
                    completion(Timeline(entries: [entries[0], StatsEntry(date: end, load: load)], policy: .after(end.addingTimeInterval(5))))
                    return
                }
                let old = s.updatedAt.addingTimeInterval(3 * 3600)
                if old <= now { entries[0].stale = true } else { entries.append(StatsEntry(date: old, load: load, stale: true)) }
            }
            // كل نصف ساعة، وبعد منتصف الليل بتوقيت الرياض مباشرة حتى يبدأ اليوم الجديد
            let midnight = Store.riyadh.date(byAdding: .day, value: 1, to: Store.riyadh.startOfDay(for: now))!.addingTimeInterval(30)
            completion(Timeline(entries: entries, policy: .after(min(now.addingTimeInterval(load == .locked ? 300 : 1800), midnight))))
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
            case .ok(let all):
                let s = all.back(entry.back), last = entry.back >= (all.days?.count ?? 0)
                if family == .systemSmall {
                    SmallBody(s: s, stale: entry.stale, back: entry.back) { older in
                        Button(intent: ShowDayIntent(older: older)) { DayArrow(older: older, on: older ? !last : entry.back > 0, width: 25, height: 26) }.buttonStyle(.plain)
                    } complaints: {
                        Button(intent: OpenComplaintsIntent()) { ComplaintsPill(count: s.openComplaints, height: 30, size: 16) }.buttonStyle(.plain)
                    }
                } else {
                    MediumBody(s: s, stale: entry.stale, back: entry.back) { older in
                        Button(intent: ShowDayIntent(older: older)) { DayArrow(older: older, on: older ? !last : entry.back > 0) }.buttonStyle(.plain)
                    } complaints: {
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
