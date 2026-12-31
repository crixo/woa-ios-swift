import Combine

@MainActor
protocol AuthenticationProviding: ObservableObject
where ObjectWillChangePublisher == ObservableObjectPublisher {
    var isSignedIn: Bool { get }

    func signIn() async throws
    func signOut() async
    func getIDToken() async throws -> String
}
