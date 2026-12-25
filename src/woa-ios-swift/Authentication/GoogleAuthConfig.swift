import Foundation
import AppAuth
import Security

// MARK: - Configuration

enum GoogleAuthConfig {
    /// Client ID of an OAuth client of type **iOS** created in Google Cloud Console
    /// (APIs & Services > Credentials). iOS clients have NO client secret.
    static let clientID = value(for: "GoogleIOSClientID")

    static let scopes = [OIDScopeOpenID, OIDScopeProfile, OIDScopeEmail]

    /// Static endpoints, so no discovery request is needed.
    static let serviceConfiguration = OIDServiceConfiguration(
        authorizationEndpoint: URL(string: "https://accounts.google.com/o/oauth2/v2/auth")!,
        tokenEndpoint: URL(string: "https://oauth2.googleapis.com/token")!
    )
    static let revokeEndpoint = URL(string: "https://oauth2.googleapis.com/revoke")!

    /// Google's iOS redirect scheme is the reversed client ID:
    /// "123-abc.apps.googleusercontent.com" -> "com.googleusercontent.apps.123-abc"
    static var redirectURI: URL {
        let scheme = clientID.split(separator: ".").reversed().joined(separator: ".")
        return URL(string: "\(scheme):/oauthredirect")!
    }
    
    private static func value(for key: String) -> String {
        (Bundle.main.object(forInfoDictionaryKey: key) as? String) ?? ""
    }
}

// MARK: - Keychain

enum KeychainStore {
    struct KeychainError: Error { let status: OSStatus }

    private static let service = Bundle.main.bundleIdentifier ?? "GoogleAuth"

    private static func baseQuery(_ account: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: account]
    }

    static func save(_ data: Data, account: String) throws {
        let attrs: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        ]
        var status = SecItemUpdate(baseQuery(account) as CFDictionary, attrs as CFDictionary)
        if status == errSecItemNotFound {
            status = SecItemAdd(baseQuery(account).merging(attrs) { $1 } as CFDictionary, nil)
        }
        guard status == errSecSuccess else { throw KeychainError(status: status) }
    }

    static func load(account: String) -> Data? {
        var query = baseQuery(account)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: AnyObject?
        guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess else { return nil }
        return result as? Data
    }

    static func delete(account: String) {
        SecItemDelete(baseQuery(account) as CFDictionary)
    }
}
