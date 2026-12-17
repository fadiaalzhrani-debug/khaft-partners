import SwiftUI

/// الشكل المعتمد «كل فاتورة مربع»: أخضر مدفوعة، بنفسجي انرسلت وما اندفعت، رمادي ما انرسلت.
enum Ink {
    static func hex(_ v: UInt32) -> Color {
        Color(.sRGB, red: Double((v >> 16) & 255) / 255, green: Double((v >> 8) & 255) / 255, blue: Double(v & 255) / 255, opacity: 1)
    }
    static let bg = hex(0x0F1217), lime = hex(0xC6FF4F), gold = hex(0xFFC83D), violet = hex(0x8E7BFF), track = hex(0x252A33), gray = hex(0xA9B0BC), red = hex(0xFF6B57), redInk = hex(0x1A0704)
}

struct Metric: View {
    let icon: String, value: String, size: CGFloat, tint: Color, label: String
    var color: Color = .white
    var body: some View {
        HStack(spacing: size * 0.28) {
            Image(systemName: icon).font(.system(size: size * 0.86, weight: .bold)).foregroundStyle(tint)
            Text(value).font(.system(size: size, weight: .bold)).foregroundStyle(color).monospacedDigit()
        }
        .lineLimit(1)
        .minimumScaleFactor(0.55)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
    }
}

struct Squares: View {
    let s: DayStats, height: CGFloat, gap: CGFloat, radius: CGFloat
    var body: some View {
        let total = max(s.invoicesTotal, 0), paid = min(max(s.invoicesPaid, 0), total), sent = min(max(s.invoicesSentUnpaid, 0), total - paid)
        GeometryReader { g in
            if total == 0 {
                RoundedRectangle(cornerRadius: radius, style: .continuous).fill(Ink.track)
            } else {
                // زحمة طلبات: الفراغ يضيق قبل ما تختفي المربعات
                let sp = min(gap, g.size.width / CGFloat(total) * 0.22)
                HStack(spacing: sp) {
                    ForEach(0..<total, id: \.self) { i in
                        RoundedRectangle(cornerRadius: min(radius, g.size.width / CGFloat(total) * 0.3), style: .continuous)
                            .fill(i < paid ? Ink.lime : i < paid + sent ? Ink.violet : Ink.track)
                    }
                }
            }
        }
        .frame(height: height)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("فواتير اليوم \(total)، انرسل منها \(s.invoicesSent)، واندفع \(paid)")
    }
}

struct ComplaintsPill: View {
    let count: Int, height: CGFloat, size: CGFloat
    var body: some View {
        HStack(spacing: size * 0.35) {
            Image(systemName: "exclamationmark.bubble").font(.system(size: size * 0.92, weight: .bold))
            Text(Fmt.n(count)).font(.system(size: size, weight: .bold)).monospacedDigit()
        }
        .foregroundStyle(count > 0 ? Ink.redInk : Color.white)
        .lineLimit(1)
        .fixedSize()
        .padding(.horizontal, height * 0.38)
        .frame(height: height)
        .background(Capsule().fill(count > 0 ? Ink.red : Ink.track))
        .contentShape(Capsule())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(count > 0 ? "شكاوى تنتظرك \(count)، افتحها" : "ما فيه شكاوى، افتح الصفحة")
    }
}

struct Income: View {
    let s: DayStats, size: CGFloat
    var body: some View {
        Text(Fmt.n(s.income)).font(.system(size: size, weight: .bold)).monospacedDigit().tracking(-size * 0.02)
            .foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.45).privacySensitive()
            .padding(.top, -size * 0.2).padding(.bottom, -size * 0.14)   // ارتفاع السطر أكبر من الرقم نفسه
            .accessibilityLabel("دخل اليوم \(Fmt.n(s.income)) ريال")
    }
}

/// المدفوع من طلبات اليوم (بالأخضر)
struct Paid: View {
    let s: DayStats, size: CGFloat
    var body: some View {
        Metric(icon: "banknote", value: Fmt.n(s.paid), size: size, tint: Ink.lime, label: "المدفوع \(Fmt.n(s.paid)) ريال", color: Ink.lime).privacySensitive()
    }
}

struct Profit: View {
    let s: DayStats, size: CGFloat
    var body: some View {
        let neg = s.profit < 0
        Metric(icon: neg ? "arrow.down.right" : "arrow.up.right", value: Fmt.n(abs(s.profit)), size: size, tint: neg ? Ink.red : Ink.gold,
               label: neg ? "خسارة اليوم \(Fmt.n(abs(s.profit))) ريال" : "صافي ربح اليوم \(Fmt.n(s.profit)) ريال", color: neg ? Ink.red : Ink.gold)
            .privacySensitive()
    }
}

struct StaleClock: View {
    var body: some View { Image(systemName: "clock").font(.system(size: 12, weight: .semibold)).foregroundStyle(Ink.gray).accessibilityLabel("الأرقام قديمة") }
}

/// سهم الأيام: اليمين للي قبل، واليسار يرجّع لليوم
struct DayArrow: View {
    let older: Bool, on: Bool
    var width: CGFloat = 34, height: CGFloat = 28
    var body: some View {
        Image(systemName: older ? "chevron.right" : "chevron.left").font(.system(size: 14, weight: .bold))
            .foregroundStyle(on ? Color.white : Ink.gray.opacity(0.35))
            .frame(width: width, height: height)
            .background(Capsule().fill(Ink.track.opacity(on ? 1 : 0.45)))
            .contentShape(Rectangle())
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(older ? "اليوم اللي قبل" : "اليوم اللي بعد")
    }
}

struct DayLabel: View {
    let s: DayStats, past: Bool, size: CGFloat
    var body: some View {
        Text(s.dayLabel).font(.system(size: size, weight: .bold)).monospacedDigit().foregroundStyle(past ? Color.white : Ink.gray)
            .lineLimit(1).minimumScaleFactor(0.7).accessibilityLabel("يوم \(s.dayLabel)")
    }
}

/// complaints وarrow: الأزرار نفسها تجي من برّا. back: كم يوم رجعنا
struct MediumBody<C: View, A: View>: View {
    let s: DayStats, stale: Bool, back: Int
    @ViewBuilder let arrow: (Bool) -> A
    @ViewBuilder let complaints: () -> C
    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 10) {
                Income(s: s, size: 52)
                Spacer(minLength: 0)
                if stale { StaleClock().padding(.top, 8) }
                VStack(alignment: .trailing, spacing: 1) {
                    HStack(spacing: 4) {
                        arrow(true)
                        DayLabel(s: s, past: back > 0, size: 15).frame(width: 46)
                        arrow(false)
                    }
                    HStack(spacing: 11) {
                        Paid(s: s, size: 18)
                        Profit(s: s, size: 18)
                    }
                }
            }
            Spacer(minLength: 3)
            Squares(s: s, height: 22, gap: 6, radius: 7)
            Spacer(minLength: 3)
            HStack(spacing: 18) {
                Metric(icon: "checkmark", value: Fmt.n(s.invoicesPaid), size: 20, tint: Ink.lime, label: "فواتير مدفوعة \(s.invoicesPaid)")
                Metric(icon: "paperplane", value: Fmt.n(s.invoicesSent), size: 20, tint: Ink.violet, label: "فواتير انرسلت \(s.invoicesSent)")
                if back == 0 { Metric(icon: "calendar", value: Fmt.n(s.bookingsAhead), size: 20, tint: Ink.gray, label: "الحجوزات الجاية \(s.bookingsAhead)") }
                Spacer(minLength: 0)
                complaints()
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

struct SmallBody<C: View, A: View>: View {
    let s: DayStats, stale: Bool, back: Int
    @ViewBuilder let arrow: (Bool) -> A
    @ViewBuilder let complaints: () -> C
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 3) {
                Income(s: s, size: 32)
                Spacer(minLength: 0)
                arrow(true)
                arrow(false)
            }
            HStack(spacing: 4) {
                Paid(s: s, size: 15)
                Spacer(minLength: 0)
                Profit(s: s, size: 15)
            }
            .padding(.top, 5)
            Spacer(minLength: 3)
            Squares(s: s, height: 16, gap: 4, radius: 5)
            Spacer(minLength: 3)
            HStack {
                if back > 0 { DayLabel(s: s, past: true, size: 17) } else { Metric(icon: "calendar", value: Fmt.n(s.bookingsAhead), size: 17, tint: Ink.gray, label: "الحجوزات الجاية \(s.bookingsAhead)") }
                if stale { StaleClock() }
                Spacer(minLength: 0)
                complaints()
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

struct LockBody: View {
    var body: some View {
        Image(systemName: "lock.fill").font(.system(size: 30, weight: .semibold)).foregroundStyle(Ink.gray)
            .frame(maxWidth: .infinity, maxHeight: .infinity).accessibilityLabel("سجّل دخولك في التطبيق")
    }
}

struct WaitBody: View {
    var body: some View {
        Image(systemName: "wifi.slash").font(.system(size: 26, weight: .semibold)).foregroundStyle(Ink.gray)
            .frame(maxWidth: .infinity, maxHeight: .infinity).accessibilityLabel("ما فيه اتصال")
    }
}
