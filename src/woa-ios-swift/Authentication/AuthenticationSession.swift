import Combine

@MainActor
final class AuthenticationSession: ObservableObject {
    @Published private(set) var isSignedIn: Bool

    private let provider: any AuthenticationProviding
    private var providerUpdates: AnyCancellable?

    init(provider: any AuthenticationProviding) {
        self.provider = provider
        isSignedIn = provider.isSignedIn
        providerUpdates = provider.objectWillChange.sink { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.isSignedIn = self.provider.isSignedIn
            }
        }
    }

    func signIn() async throws {
        try await provider.signIn()
        isSignedIn = provider.isSignedIn
    }

    func signOut() async {
        await provider.signOut()
        isSignedIn = provider.isSignedIn
    }

    func getIDToken() async throws -> String {
        try await provider.getIDToken()
    }
}
