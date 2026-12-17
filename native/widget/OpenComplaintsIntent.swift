import AppIntents
import Foundation

/// زر الشكاوى في الحجم الصغير. الملف في التطبيق والويدجت معًا حتى يفتح التطبيق وينفّذ داخله.
@available(iOS 17.0, *)
struct OpenComplaintsIntent: AppIntent {
    static var title: LocalizedStringResource = "فتح الشكاوى"
    static var isDiscoverable: Bool = false
    static var openAppWhenRun: Bool = true

    @MainActor
    func perform() async throws -> some IntentResult {
        KhVault.set("link", "complaints|\(Date().timeIntervalSince1970)")
        NotificationCenter.default.post(name: Notification.Name("khWidgetLink"), object: nil)
        return .result()
    }
}
