import Foundation
import SwiftUI

struct AppRootView: View {
    private let uiTestService: PazienteService?
    private let uiTestAuthenticationSession: AuthenticationSession?

    init(arguments: [String] = ProcessInfo.processInfo.arguments) {
        if arguments.contains("--ui-testing-auth") {
            uiTestService = PazienteUITestService.make()
            uiTestAuthenticationSession = AuthenticationSession(
                provider: UITestAuthenticationProvider(
                    isSignedIn: arguments.contains("--ui-testing-authenticated")
                )
            )
        } else if arguments.contains("--ui-testing") {
            uiTestService = PazienteUITestService.make()
            uiTestAuthenticationSession = nil
        } else {
            uiTestService = nil
            uiTestAuthenticationSession = nil
        }
    }

    var body: some View {
        if let uiTestService {
            if let uiTestAuthenticationSession {
                ContentView(service: uiTestService)
                    .environmentObject(uiTestAuthenticationSession)
            } else {
                NavigationStack {
                    PazienteDetailView(
                        service: uiTestService,
                        patientID: 17
                    )
                }
            }
        } else {
            ProductionAppRootView()
        }
    }
}

private struct ProductionAppRootView: View {
    @StateObject private var auth: AuthenticationSession

    init() {
        _auth = StateObject(
            wrappedValue: AuthenticationSession(provider: GoogleAuthService())
        )
    }

    var body: some View {
        ContentView()
            .environmentObject(auth)
    }
}
