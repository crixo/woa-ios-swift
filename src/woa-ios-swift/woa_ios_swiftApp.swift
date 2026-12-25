//
//  woa_ios_swiftApp.swift
//  woa-ios-swift
//
//  Created by Cristiano Degiorgis on 11/12/2026.
//

import SwiftUI

@main
struct woa_ios_swiftApp: App {
    @StateObject private var auth = GoogleAuthService()

    var body: some Scene {
        WindowGroup {
            ContentView().environmentObject(auth)
        }
    }
}
