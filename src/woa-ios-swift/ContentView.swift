//
//  ContentView.swift
//  woa-ios-swift
//
//  Created by Cristiano Degiorgis on 11/12/2026.
//

import SwiftUI

struct ContentView: View {
    @EnvironmentObject var auth: GoogleAuthService
    @State private var message = ""

    var body: some View {
        VStack(spacing: 16) {
            if auth.isSignedIn {
                Text("Signed in").font(.headline)
                Button("Print ID token") { Task { await printIDToken() } }
                Button("Print access token") { Task { await printAccessToken() } }
                Button("Sign out", role: .destructive) { Task { await auth.signOut() } }
            } else {
                Button("Sign in with Google") {
                    Task {
                        do { try await auth.signIn() }
                        catch GoogleAuthError.cancelled { }
                        catch { message = error.localizedDescription }
                    }
                }
                .buttonStyle(.borderedProminent)
            }
            if !message.isEmpty { Text(message).font(.footnote).foregroundStyle(.secondary) }
        }
        .padding()
    }

    private func callBackend() async {
        do {
            var req = URLRequest(url: URL(string: "https://api.example.com/me")!)
            req = try await auth.authorized(req)          // adds "Authorization: Bearer <Google ID token>"
            let (data, _) = try await URLSession.shared.data(for: req)
            message = String(decoding: data, as: UTF8.self)
        } catch {
            message = error.localizedDescription
        }
    }
    
    private func printIDToken() async {
        do {
            let token = try await auth.getIDToken()
            print(token)

        } catch {
            message = error.localizedDescription
        }
    }
    
    private func printAccessToken() async {
        do {
            let token = try await auth.validAccessToken()
            print(token)

        } catch {
            message = error.localizedDescription
        }
    }
}

#Preview {
    ContentView()
}
