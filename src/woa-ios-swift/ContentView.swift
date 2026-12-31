//
//  ContentView.swift
//  woa-ios-swift
//
//  Created by Cristiano Degiorgis on 11/12/2026.
//

import SwiftUI
import os

struct ContentView: View {
    @EnvironmentObject var auth: AuthenticationSession
    @State private var signInErrorMessage: String?
    private let injectedService: PazienteService?

    init(service: PazienteService? = nil) {
        injectedService = service
    }

    var body: some View {
        Group {
            if auth.isSignedIn {
                NavigationStack {
                    PazienteSearchView(service: patientService)
                }
            } else {
                signInView
            }
        }
        .alert(
            "common.error",
            isPresented: Binding(
                get: { signInErrorMessage != nil },
                set: { if !$0 { signInErrorMessage = nil } }
            )
        ) {
            Button("common.ok", role: .cancel) {}
        } message: {
            if let signInErrorMessage {
                Text(signInErrorMessage)
            }
        }
    }

    private var signInView: some View {
        VStack {
            Text("auth.signIn.prompt")
            Button("auth.signIn") {
                Task {
                    do {
                        try await auth.signIn()
                    } catch AuthenticationError.cancelled {
                        return
                    } catch {
                        AppLogger.authentication.error("Sign-in failed")
                        signInErrorMessage = String(localized: "auth.signIn.error")
                    }
                }
            }
            .buttonStyle(.borderedProminent)
            .accessibilityIdentifier("auth.signIn")
        }
        .padding()
    }

    private var patientService: PazienteService {
        if let injectedService {
            return injectedService
        }
        let baseURL = Bundle.main.object(forInfoDictionaryKey: "WOAAPIBaseURL") as? String ?? ""
        return PazienteService(
            client: APIClient(baseURL: baseURL),
            tokenProvider: { try await auth.getIDToken() }
        )
    }
}

#Preview {
    let auth = AuthenticationSession(provider: GoogleAuthService())
    ContentView()
        .environmentObject(auth)
}
