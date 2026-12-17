import SwiftUI

/// الشكل المعتمد «كل فاتورة مربع»: بنفسجي مدفوعة، أخضر انرسلت وما اندفعت، رمادي ما انرسلت.
enum Ink {
    static func hex(_ v: UInt32) -> Color {
        Color(.sRGB, red: Double((v >> 16) & 255) / 255, green: Double((v >> 8) & 255) / 255, blue: Double(v & 255) / 255, opacity: 1)
    }
    static let bg = hex(0x0F1217), lime = hex(0xC6FF4F), violet = hex(0x8E7BFF), track = hex(0x252A33), gray = hex(0xA9B0BC), red = hex(0xFF6B57), redInk = hex(0x1A0704)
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
                            .fill(i < paid ? Ink.violet : i < paid + sent ? Ink.lime : Ink.track)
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

struct Profit: View {
    let s: DayStats, size: CGFloat
    var body: some View {
        let neg = s.profit < 0
        Metric(icon: neg ? "arrow.down.right" : "arrow.up.right", value: Fmt.n(abs(s.profit)), size: size, tint: neg ? Ink.red : Ink.lime,
               label: neg ? "خسارة اليوم \(Fmt.n(abs(s.profit))) ريال" : "صافي ربح اليوم \(Fmt.n(s.profit)) ريال", color: neg ? Ink.red : Ink.lime)
            .privacySensitive()
    }
}

struct StaleClock: View {
    var body: some View { Image(systemName: "clock").font(.system(size: 12, weight: .semibold)).foregroundStyle(Ink.gray).accessibilityLabel("الأرقام قديمة") }
}

/// complaints: الزر نفسه يجي من برّا (رابط في المتوسط، ونيّة في الصغير)
struct MediumBody<C: View>: View {
    let s: DayStats, stale: Bool
    @ViewBuilder let complaints: () -> C
    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 10) {
                Income(s: s, size: 52)
                Spacer(minLength: 0)
                if stale { StaleClock().padding(.top, 4) }
                Profit(s: s, size: 24)
            }
            Spacer(minLength: 4)
            Squares(s: s, height: 26, gap: 6, radius: 8)
            Spacer(minLength: 4)
            HStack(spacing: 18) {
                Metric(icon: "checkmark", value: Fmt.n(s.invoicesPaid), size: 20, tint: Ink.violet, label: "فواتير مدفوعة \(s.invoicesPaid)")
                Metric(icon: "paperplane", value: Fmt.n(s.invoicesSent), size: 20, tint: Ink.lime, label: "فواتير انرسلت \(s.invoicesSent)")
                Metric(icon: "calendar", value: Fmt.n(s.bookingsTomorrow), size: 20, tint: Ink.gray, label: "حجوزات بكرة \(s.bookingsTomorrow)")
                Spacer(minLength: 0)
                complaints()
            }
        }
        .environment(\.layoutDirection, .rightToLeft)
    }
}

struct SmallBody<C: View>: View {
    let s: DayStats, stale: Bool
    @ViewBuilder let complaints: () -> C
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Income(s: s, size: 41)
            HStack(spacing: 6) {
                Profit(s: s, size: 19)
                Spacer(minLength: 0)
                if stale { StaleClock() }
            }
            .padding(.top, 6)
            Spacer(minLength: 4)
            Squares(s: s, height: 18, gap: 4, radius: 5)
            Spacer(minLength: 4)
            HStack {
                Metric(icon: "calendar", value: Fmt.n(s.bookingsTomorrow), size: 17, tint: Ink.gray, label: "حجوزات بكرة \(s.bookingsTomorrow)")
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
