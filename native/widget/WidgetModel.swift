import Foundation

struct DayStats: Codable, Equatable {
    var income: Double
    var paid: Double
    var profit: Double
    var invoicesTotal: Int
    var invoicesSent: Int
    var invoicesPaid: Int
    var invoicesSentUnpaid: Int
    var bookingsAhead: Int
    var openComplaints: Int
    var updatedAt: Date
    var day: String? = nil
    var days: [PastDay]? = nil

    /// 0 اليوم، 1 أمس، وهكذا. الشكاوى تبقى عددها الحالي
    func back(_ n: Int) -> DayStats {
        guard n > 0, let d = days, n <= d.count else { return self }
        let p = d[n - 1]
        return DayStats(income: p.income, paid: p.paid, profit: p.profit, invoicesTotal: p.invoicesTotal, invoicesSent: p.invoicesSent, invoicesPaid: p.invoicesPaid, invoicesSentUnpaid: p.invoicesSentUnpaid,
                        bookingsAhead: 0, openComplaints: openComplaints, updatedAt: updatedAt, day: p.day)
    }

    /// 2026-12-16 تصير 16/12
    var dayLabel: String {
        let p = (day ?? "").split(separator: "-").compactMap { Int($0) }
        return p.count == 3 ? "\(p[2])/\(p[1])" : ""
    }
}

struct PastDay: Codable, Equatable {
    var day: String
    var income: Double
    var paid: Double
    var profit: Double
    var invoicesTotal: Int
    var invoicesSent: Int
    var invoicesPaid: Int
    var invoicesSentUnpaid: Int
}

enum Fmt {
    static let en: NumberFormatter = {
        let f = NumberFormatter()
        f.locale = Locale(identifier: "en_US")
        f.numberStyle = .decimal
        f.maximumFractionDigits = 0
        f.roundingMode = .halfUp
        return f
    }()
    static func n(_ v: Double) -> String { en.string(from: NSNumber(value: v)) ?? "0" }
    static func n(_ v: Int) -> String { n(Double(v)) }
}
