import Foundation
import Security

/// خزنة صغيرة مشتركة بين التطبيق والويدجت (Keychain Sharing)، تشتغل والجوال مقفل بعد أول فتح له.
enum KhVault {
    private static let service = "kh-widget"
    // ثابتة ومطابقة لصلاحيات التوقيع: بدون اكتشاف وقت التشغيل حتى ما يعلّق القفل لو تعثّر أول مرة
    private static let group = "FFPLHD6XJ9.com.khafet.partners.shared"

    private static func query(_ key: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: key, kSecAttrAccessGroup as String: group]
    }

    static func get(_ key: String) -> String? {
        var q = query(key)
        q[kSecReturnData as String] = true
        q[kSecMatchLimit as String] = kSecMatchLimitOne
        var out: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let d = out as? Data else { return nil }
        return String(data: d, encoding: .utf8)
    }

    @discardableResult
    static func set(_ key: String, _ value: String?) -> Bool {
        var q = query(key)
        SecItemDelete(q as CFDictionary)
        guard let value else { return true }
        q[kSecValueData as String] = Data(value.utf8)
        q[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(q as CFDictionary, nil) == errSecSuccess
    }
}
