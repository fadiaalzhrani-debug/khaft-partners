import AppIntents
import Foundation

/// اليوم المعروض. يرجع لليوم الحالي لحاله بعد عشر دقايق. الويدجت وحده يستخدمه
enum DayPick {
    static let hold: TimeInterval = 600
    private static let dayKey = "pick-day", atKey = "pick-at"

    static var until: Date? {
        let at = UserDefaults.standard.double(forKey: atKey)
        let end = Date(timeIntervalSince1970: at + hold)
        return end > Date() ? end : nil
    }

    /// كم يوم رجعنا. بالتاريخ نفسه حتى ما يتغيّر اليوم المعروض بعد منتصف الليل
    static func back(in s: DayStats) -> Int {
        guard until != nil, let d = UserDefaults.standard.string(forKey: dayKey), let i = s.days?.firstIndex(where: { $0.day == d }) else { return 0 }
        return i + 1
    }

    static func move(older: Bool, in s: DayStats) {
        let n = min(max(back(in: s) + (older ? 1 : -1), 0), s.days?.count ?? 0)
        if n == 0 { UserDefaults.standard.removeObject(forKey: dayKey) } else {
            UserDefaults.standard.set(s.days![n - 1].day, forKey: dayKey)
        }
        UserDefaults.standard.set(Date().timeIntervalSince1970, forKey: atKey)
    }
}

struct ShowDayIntent: AppIntent {
    static var title: LocalizedStringResource = "يوم ثاني"
    static var isDiscoverable: Bool = false

    @Parameter(title: "اللي قبل") var older: Bool

    init() { older = true }
    init(older: Bool) { self.older = older }

    func perform() async throws -> some IntentResult {
        if let s = Store.cached { DayPick.move(older: older, in: s) }
        return .result()
    }
}
