import Foundation

struct DayStats: Codable, Equatable {
    var income: Double
    var profit: Double
    var invoicesTotal: Int
    var invoicesSent: Int
    var invoicesPaid: Int
    var invoicesSentUnpaid: Int
    var bookingsTomorrow: Int
    var openComplaints: Int
    var updatedAt: Date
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
