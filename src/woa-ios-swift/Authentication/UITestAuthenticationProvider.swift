import Combine

@MainActor
final class UITestAuthenticationProvider: AuthenticationProviding {
    @Published private(set) var isSignedIn: Bool

    init(isSignedIn: Bool = false) {
        self.isSignedIn = isSignedIn
    }

    func signIn() async throws {
        isSignedIn = true
    }

    func signOut() async {
        isSignedIn = false
    }

    func getIDToken() async throws -> String {
        "ui-test-token"
    }
}
