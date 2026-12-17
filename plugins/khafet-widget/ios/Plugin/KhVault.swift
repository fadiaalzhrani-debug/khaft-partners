import Foundation
import Security

/// خزنة صغيرة مشتركة بين التطبيق والويدجت (Keychain Sharing)، تشتغل والجوال مقفل بعد أول فتح له.
enum KhVault {
    private static let service = "kh-widget"
    private static let suffix = "com.khafet.partners.shared"

    /// المجموعة تبدأ بمعرّف الفريق، ونعرفه من أول عنصر يحفظه النظام لنا
    private static let group: String? = {
        let base: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: "kh-seed", kSecAttrAccount as String: "kh-seed"]
        var q = base
        q[kSecReturnAttributes as String] = true
        q[kSecMatchLimit as String] = kSecMatchLimitOne
        var out: CFTypeRef?
        if SecItemCopyMatching(q as CFDictionary, &out) != errSecSuccess {
            var a = base
            a[kSecValueData as String] = Data("1".utf8)
            a[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            a[kSecReturnAttributes as String] = true
            guard SecItemAdd(a as CFDictionary, &out) == errSecSuccess else { return nil }
        }
        guard let g = (out as? [String: Any])?[kSecAttrAccessGroup as String] as? String, let team = g.split(separator: ".").first else { return nil }
        return "\(team).\(suffix)"
    }()

    private static func query(_ key: String) -> [String: Any]? {
        guard let group else { return nil }
        return [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: key, kSecAttrAccessGroup as String: group]
    }

    static func get(_ key: String) -> String? {
        guard var q = query(key) else { return nil }
        q[kSecReturnData as String] = true
        q[kSecMatchLimit as String] = kSecMatchLimitOne
        var out: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let d = out as? Data else { return nil }
        return String(data: d, encoding: .utf8)
    }

    @discardableResult
    static func set(_ key: String, _ value: String?) -> Bool {
        guard var q = query(key) else { return false }
        SecItemDelete(q as CFDictionary)
        guard let value else { return true }
        q[kSecValueData as String] = Data(value.utf8)
        q[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(q as CFDictionary, nil) == errSecSuccess
    }
}
