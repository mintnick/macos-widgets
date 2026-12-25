import Foundation
import Security

/// API keys, kept in the login keychain.
enum APIKeychain {
    private static func query(_ provider: TranslationProvider) -> [CFString: Any] {
        [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: "local.macos-widgets.MacWidgets.translate",
            kSecAttrAccount: provider.rawValue,
        ]
    }

    /// Doesn't read the key itself, so macOS never asks for permission here.
    static func hasKey(for provider: TranslationProvider) -> Bool {
        SecItemCopyMatching(query(provider) as CFDictionary, nil) == errSecSuccess
    }

    static func key(for provider: TranslationProvider) throws -> String? {
        var query = query(provider)
        query[kSecReturnData] = true
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        try check(status)
        return (result as? Data).flatMap { String(data: $0, encoding: .utf8) }
    }

    static func save(_ key: String, for provider: TranslationProvider) throws {
        try delete(for: provider)
        var item = query(provider)
        item[kSecAttrLabel] = "MacWidgets 翻译（\(provider.name)）"
        item[kSecValueData] = Data(key.utf8)
        try check(SecItemAdd(item as CFDictionary, nil))
    }

    static func delete(for provider: TranslationProvider) throws {
        let status = SecItemDelete(query(provider) as CFDictionary)
        if status != errSecItemNotFound { try check(status) }
    }

    private static func check(_ status: OSStatus) throws {
        guard status != errSecSuccess else { return }
        let reason = SecCopyErrorMessageString(status, nil) as String? ?? "\(status)"
        throw TranslationFailure(message: "钥匙串出错：\(reason)")
    }
}
