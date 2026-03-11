import Foundation
import Security

/// Manages secure storage of API keys in the iOS Keychain
public class KeychainManager {

    // MARK: - Singleton

    public static let shared = KeychainManager()

    private init() {}

    // MARK: - Constants

    private let service = "dev.kait.sottovocce.apikeys"

    // MARK: - Public Methods

    /// Save an API key securely to the keychain
    /// - Parameters:
    ///   - key: The API key to save
    ///   - provider: The AI provider this key is for
    /// - Throws: KeychainError if the save operation fails
    public func saveAPIKey(_ key: String, for provider: AIProvider) throws {
        let data = Data(key.utf8)
        let account = provider.rawValue

        // First try to delete any existing key
        try? deleteAPIKey(for: provider)

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
        ]

        let status = SecItemAdd(query as CFDictionary, nil)

        guard status == errSecSuccess else {
            throw KeychainError.saveFailed(status)
        }
    }

    /// Retrieve an API key from the keychain
    /// - Parameter provider: The AI provider to retrieve the key for
    /// - Returns: The API key if found, nil otherwise
    /// - Throws: KeychainError if the retrieval operation fails
    public func getAPIKey(for provider: AIProvider) throws -> String? {
        let account = provider.rawValue

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        if status == errSecItemNotFound {
            return nil
        }

        guard status == errSecSuccess else {
            throw KeychainError.retrieveFailed(status)
        }

        guard let data = result as? Data,
              let key = String(data: data, encoding: .utf8) else {
            throw KeychainError.invalidData
        }

        return key
    }

    /// Delete an API key from the keychain
    /// - Parameter provider: The AI provider to delete the key for
    /// - Throws: KeychainError if the deletion operation fails
    public func deleteAPIKey(for provider: AIProvider) throws {
        let account = provider.rawValue

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]

        let status = SecItemDelete(query as CFDictionary)

        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.deleteFailed(status)
        }
    }

    /// Check if an API key exists for a provider
    /// - Parameter provider: The AI provider to check
    /// - Returns: True if a key exists, false otherwise
    public func hasAPIKey(for provider: AIProvider) -> Bool {
        do {
            return try getAPIKey(for: provider) != nil
        } catch {
            return false
        }
    }

    /// Get all providers that have API keys stored
    /// - Returns: Array of providers with stored keys
    public func providersWithKeys() -> [AIProvider] {
        AIProvider.allCases.filter { provider in
            provider.requiresAPIKey && hasAPIKey(for: provider)
        }
    }

    /// Delete all API keys (useful for logout/reset)
    public func deleteAllAPIKeys() throws {
        for provider in AIProvider.allCases where provider.requiresAPIKey {
            try? deleteAPIKey(for: provider)
        }
    }
}

// MARK: - Error Types

public enum KeychainError: LocalizedError {
    case saveFailed(OSStatus)
    case retrieveFailed(OSStatus)
    case deleteFailed(OSStatus)
    case invalidData

    public var errorDescription: String? {
        switch self {
        case .saveFailed(let status):
            return "Failed to save API key to keychain (status: \(status))"
        case .retrieveFailed(let status):
            return "Failed to retrieve API key from keychain (status: \(status))"
        case .deleteFailed(let status):
            return "Failed to delete API key from keychain (status: \(status))"
        case .invalidData:
            return "Invalid data retrieved from keychain"
        }
    }
}
