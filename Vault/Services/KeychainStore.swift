import Foundation
import Security
import CryptoKit

// §10.2 — per-device 256-bit AES key, stored in Keychain. Race-free first-run
// generation: SecItemAdd with kSecAttrAccessibleWhenUnlocked.
enum KeychainStore {

    private static let service = "com.flocktechnologies.vault.app"
    private static let account = "vault.backup.symmetricKey"
    private static let lock = NSLock()

    static func loadOrCreateSymmetricKey() throws -> SymmetricKey {
        lock.lock()
        defer { lock.unlock() }
        if let existing = try? loadKey() { return existing }
        return try createKey()
    }

    private static func loadKey() throws -> SymmetricKey {
        let query: [String: Any] = [
            kSecClass as String:         kSecClassGenericPassword,
            kSecAttrService as String:   service,
            kSecAttrAccount as String:   account,
            kSecMatchLimit as String:    kSecMatchLimitOne,
            kSecReturnData as String:    true
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data else {
            throw BackupError.keyMissing
        }
        return SymmetricKey(data: data)
    }

    private static func createKey() throws -> SymmetricKey {
        let key = SymmetricKey(size: .bits256)
        let data = key.withUnsafeBytes { Data($0) }
        let query: [String: Any] = [
            kSecClass as String:           kSecClassGenericPassword,
            kSecAttrService as String:     service,
            kSecAttrAccount as String:     account,
            kSecAttrAccessible as String:  kSecAttrAccessibleWhenUnlocked,
            kSecAttrSynchronizable as String: false,
            kSecValueData as String:       data
        ]
        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw BackupError.keychainWriteFailed(status)
        }
        return key
    }

    // §10.4 wipe — used during import "replace" flow.
    static func wipeKey() throws {
        let query: [String: Any] = [
            kSecClass as String:        kSecClassGenericPassword,
            kSecAttrService as String:  service,
            kSecAttrAccount as String:  account
        ]
        let status = SecItemDelete(query as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw BackupError.keychainWriteFailed(status)
        }
    }
}
