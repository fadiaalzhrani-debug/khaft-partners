// يرسم الويدجت الحقيقي إلى صور على جهاز البناء (swiftc مع WidgetModel وWidgetViews). أرقام وهمية
import AppKit
import SwiftUI

@MainActor func shot<V: View>(_ name: String, _ w: CGFloat, _ h: CGFloat, _ v: V) {
    let r = ImageRenderer(content: v.padding(16).frame(width: w, height: h).background(Ink.bg).clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous)).environment(\.colorScheme, .dark))
    r.scale = 3
    guard let img = r.cgImage, let d = NSBitmapImageRep(cgImage: img).representation(using: .png, properties: [:]) else { print("FAILED \(name)"); return }
    try! d.write(to: URL(fileURLWithPath: CommandLine.arguments[1] + "/" + name + ".png"))
}

@MainActor func pair(_ name: String, _ s: DayStats, stale: Bool = false, back: Int = 0, mh: CGFloat = 158) {
    shot("m-" + name, mh < 158 ? 321 : 338, mh, MediumBody(s: s, stale: stale, back: back) { DayArrow(older: $0, on: $0 || back > 0) } complaints: { ComplaintsPill(count: s.openComplaints, height: 36, size: 20) })
    shot("s-" + name, mh, mh, SmallBody(s: s, stale: stale, back: back) { DayArrow(older: $0, on: $0 || back > 0, width: 25, height: 26) } complaints: { ComplaintsPill(count: s.openComplaints, height: 30, size: 16) })
}

MainActor.assumeIsolated {
    var s = DayStats(income: 1019, paid: 763, profit: 920, invoicesTotal: 7, invoicesSent: 6, invoicesPaid: 4, invoicesSentUnpaid: 2, bookingsAhead: 4, openComplaints: 0, updatedAt: Date(), day: "2026-12-17")
    pair("0", s)
    s.openComplaints = 2
    pair("2", s)
    var y = s; y.day = "2026-12-16"; y.income = 763; y.paid = 601; y.profit = 701; y.invoicesTotal = 5; y.invoicesSent = 4; y.invoicesPaid = 3; y.invoicesSentUnpaid = 1; y.openComplaints = 2
    pair("past", y, back: 1)
    pair("past-smallphone", y, back: 1, mh: 148)
    s.openComplaints = 24; s.income = 128_450; s.paid = 96_200; s.profit = 104_300; s.invoicesTotal = 31; s.invoicesSent = 27; s.invoicesPaid = 18; s.invoicesSentUnpaid = 9; s.bookingsAhead = 14
    pair("big", s, stale: true)
    pair("empty", DayStats(income: 0, paid: 0, profit: -85, invoicesTotal: 0, invoicesSent: 0, invoicesPaid: 0, invoicesSentUnpaid: 0, bookingsAhead: 0, openComplaints: 0, updatedAt: Date()))
    shot("s-lock", 158, 158, LockBody())
}
