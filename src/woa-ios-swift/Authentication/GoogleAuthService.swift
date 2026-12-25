import Foundation
import Combine
import AppAuth
import UIKit

enum GoogleAuthError: LocalizedError {
    case cancelled, notSignedIn, noPresenter

    var errorDescription: String? {
        switch self {
        case .cancelled: return "Sign-in cancelled."
        case .notSignedIn: return "Not signed in."
        case .noPresenter: return "No view controller available to present sign-in."
        }
    }
}

@MainActor
final class GoogleAuthService: NSObject, ObservableObject {
    @Published private(set) var isSignedIn = false

    private var authState: OIDAuthState?
    private var currentFlow: OIDExternalUserAgentSession?   // keep alive while the browser is shown
    private let keychainAccount = "google.authstate"

    override init() {
        super.init()
        // Restore the previous session (access token, refresh token, ID token) from the Keychain.
        if let data = KeychainStore.load(account: keychainAccount),
           let state = try? NSKeyedUnarchiver.unarchivedObject(ofClass: OIDAuthState.self, from: data) {
            state.stateChangeDelegate = self
            authState = state
            isSignedIn = state.isAuthorized
        }
    }

    // MARK: Sign in (Authorization Code + PKCE, handled by AppAuth)

    func signIn() async throws {
        guard let presenter = Self.topViewController() else { throw GoogleAuthError.noPresenter }

        // This initializer generates the PKCE verifier/challenge (S256) and `state` automatically.
        let request = OIDAuthorizationRequest(
            configuration: GoogleAuthConfig.serviceConfiguration,
            clientId: GoogleAuthConfig.clientID,
            clientSecret: nil,                              // public client: no secret
            scopes: GoogleAuthConfig.scopes,
            redirectURL: GoogleAuthConfig.redirectURI,
            responseType: OIDResponseTypeCode,
            additionalParameters: nil
        )

        let state: OIDAuthState = try await withCheckedThrowingContinuation { cont in
            currentFlow = OIDAuthState.authState(byPresenting: request, presenting: presenter) { state, error in
                if let state {
                    cont.resume(returning: state)
                } else if let ns = error as NSError?,
                          ns.domain == OIDGeneralErrorDomain,
                          ns.code == OIDErrorCode.userCanceledAuthorizationFlow.rawValue {
                    cont.resume(throwing: GoogleAuthError.cancelled)
                } else {
                    cont.resume(throwing: error ?? GoogleAuthError.notSignedIn)
                }
            }
        }
        currentFlow = nil
        state.stateChangeDelegate = self
        authState = state
        persist()
    }

    // MARK: Tokens

    /// Returns a valid access token, refreshing it first when needed (AppAuth does this in `performAction`).
    func validAccessToken() async throws -> String {
        try await freshTokens().access
    }

    /// ID token (JWT). This is what your backend should verify to identify the user.
//    func idToken() async throws -> String {
//        guard let id = try await freshTokens().id else { throw GoogleAuthError.notSignedIn }
//        print(id)
//        return id
//    }

    func idToken() async throws -> String { try await getIDToken() }

    /// Reads `exp` from the JWT payload (no signature check; the backend does that).
    private static func isExpired(_ jwt: String, leeway: TimeInterval) -> Bool {
        let parts = jwt.split(separator: ".")
        guard parts.count == 3 else { return true }
        var b64 = String(parts[1]).replacingOccurrences(of: "-", with: "+")
                                  .replacingOccurrences(of: "_", with: "/")
        while b64.count % 4 != 0 { b64 += "=" }
        guard let data = Data(base64Encoded: b64),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let exp = obj["exp"] as? TimeInterval
        else { return true }
        return Date().timeIntervalSince1970 + leeway >= exp
    }
    
    private func freshTokens() async throws -> (access: String, id: String?) {
        guard let authState else { throw GoogleAuthError.notSignedIn }
        do {
            return try await withCheckedThrowingContinuation { cont in
                authState.performAction { access, id, error in
                    if let access {
                        cont.resume(returning: (access, id))
                    } else {
                        cont.resume(throwing: error ?? GoogleAuthError.notSignedIn)
                    }
                }
            }
        } catch let error as NSError where error.domain == OIDOAuthTokenErrorDomain {
            // e.g. invalid_grant: refresh token revoked or expired. User must sign in again.
            signOutLocally()
            throw GoogleAuthError.notSignedIn
        }
    }

    /// Adds the bearer token to a request for YOUR backend.
    func authorized(_ request: URLRequest, useIDToken: Bool = true) async throws -> URLRequest {
        var req = request
        let token = useIDToken ? try await idToken() : try await validAccessToken()
        req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        return req
    }
    
    /// ID token (JWT) for your backend. Never returns the access token.
    func getIDToken() async throws -> String {
        guard let authState else { throw GoogleAuthError.notSignedIn }

        var (_, id) = try await freshTokens()

        // performAction only refreshes when the *access* token is stale, so the
        // ID token it hands back can be old. Force a refresh if it's expired/near expiry.
        if id == nil || Self.isExpired(id!, leeway: 60) {
            authState.setNeedsTokenRefresh()
            (_, id) = try await freshTokens()
        }

        guard let id,
              id.split(separator: ".").count == 3,   // a real JWT, not "ya29..."
              !Self.isExpired(id, leeway: 0)
        else { throw GoogleAuthError.notSignedIn }

        return id
    }

    // MARK: Sign out

    func signOut() async {
        // AppAuth has no revoke helper, so call Google's endpoint directly (best effort).
        if let token = authState?.lastTokenResponse?.refreshToken ?? authState?.lastTokenResponse?.accessToken {
            var req = URLRequest(url: GoogleAuthConfig.revokeEndpoint)
            req.httpMethod = "POST"
            req.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
            req.httpBody = "token=\(token)".data(using: .utf8)
            _ = try? await URLSession.shared.data(for: req)
        }
        signOutLocally()
    }

    private func signOutLocally() {
        KeychainStore.delete(account: keychainAccount)
        authState = nil
        isSignedIn = false
    }

    // MARK: Persistence

    private func persist() {
        guard let authState,
              let data = try? NSKeyedArchiver.archivedData(withRootObject: authState, requiringSecureCoding: true)
        else { return }
        try? KeychainStore.save(data, account: keychainAccount)
        isSignedIn = authState.isAuthorized
    }

    // MARK: Presenter

    private static func topViewController() -> UIViewController? {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first { $0.activationState == .foregroundActive }
        var top = scene?.windows.first(where: \.isKeyWindow)?.rootViewController
        while let presented = top?.presentedViewController { top = presented }
        return top
    }
}

// AppAuth calls this whenever tokens change (e.g. after an automatic refresh), so the Keychain stays current.
extension GoogleAuthService: OIDAuthStateChangeDelegate {
    nonisolated func didChange(_ state: OIDAuthState) {
        Task { @MainActor in self.persist() }
    }
}
