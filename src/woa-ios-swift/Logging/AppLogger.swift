import Foundation
import os

enum AppLogger {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "woa-ios-swift"

    static let authentication = Logger(subsystem: subsystem, category: "authentication")
    static let networking = Logger(subsystem: subsystem, category: "networking")
    static let patients = Logger(subsystem: subsystem, category: "paziente")
}
