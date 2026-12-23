//
//  CrashReports.swift
//  Stamped! A City Passport
//
//  Crash and error reports to Sentry (design checklist, Error tracking), only when this build was given a DSN.
//
//  The DSN comes from SENTRY_DSN in Config.xcconfig, which is never committed (see Config.xcconfig.example), through
//  the SentryDSN key in Info.plist. Without it, and under unit or UI tests, nothing
//  starts and nothing is sent. Apple's own crash logs (TestFlight, Xcode Organizer) work either way.
//
//  What is sent: the crash or error, the app version and build, the OS and device model. Not sent: who the user is
//  (no user, IP address, device name or install ID), screenshots, the view tree, session replay, performance traces,
//  network requests or app-start sessions. Emails, tokens, keys and IDs are cut out of every message before it leaves
//  the device. Not used for tracking (PrivacyInfo.xcprivacy: Crash Data and Other Diagnostic Data, not linked).
//

import Foundation
#if canImport(Sentry)
import Sentry
#endif

enum CrashReports {
    /// The DSN from Info.plist, or nil when this build has none (the SDK then stays off).
    static func configuredDSN(_ info: [String: Any]? = Bundle.main.infoDictionary) -> String? {
        let dsn = (info?["SentryDSN"] as? String ?? "").trimmingCharacters(in: .whitespaces)
        return dsn.hasPrefix("https://") && dsn.contains("@") ? dsn : nil
    }

    private static var isUnderTest: Bool {
        let env = ProcessInfo.processInfo.environment
        let args = ProcessInfo.processInfo.arguments
        return env["XCTestConfigurationFilePath"] != nil || env["XCTestSessionIdentifier"] != nil
            || args.contains("-UITesting")
    }

    private(set) static var isRunning = false

    static func start() {
        #if canImport(Sentry)
        guard let dsn = configuredDSN(), !isUnderTest else { return }
        SentrySDK.start { options in
            options.dsn = dsn
            #if DEBUG
            if UserDefaults.standard.bool(forKey: "StampedSentryTest") {
                options.debug = true
                // An unsandboxed Debug build shares ~/Library/Caches/io.sentry, which can be unwritable on a dev Mac.
                options.cacheDirectoryPath = NSTemporaryDirectory()
            }
            #endif
            #if DEBUG
            options.environment = "debug"
            #else
            options.environment = "production"
            #endif
            // No personal data: no IP address, user, device name or pictures of the screen.
            options.sendDefaultPii = false
            #if canImport(UIKit)
            options.attachScreenshot = false
            options.attachViewHierarchy = false
            #endif
            // Crashes, hangs and errors only: no tracing, profiling, replay, sessions or network capture.
            options.tracesSampleRate = 0
            options.enableAutoPerformanceTracing = false
            options.enableAutoSessionTracking = false
            options.enableNetworkTracking = false
            options.enableNetworkBreadcrumbs = false
            options.enableCaptureFailedRequests = false
            #if os(iOS)
            options.sessionReplay.sessionSampleRate = 0
            options.sessionReplay.onErrorSampleRate = 0
            #endif
            options.beforeBreadcrumb = { crumb in
                crumb.message = crumb.message.map { scrub($0) }
                crumb.data = nil
                return crumb
            }
            options.beforeSend = { event in
                event.user = nil
                event.serverName = nil
                event.request = nil
                event.message = event.message.map { SentryMessage(formatted: scrub($0.formatted)) }
                event.exceptions?.forEach { $0.value = $0.value.map { scrub($0) } }
                event.breadcrumbs?.forEach { crumb in
                    crumb.message = crumb.message.map { scrub($0) }
                    crumb.data = nil
                }
                event.extra = nil
                return event
            }
        }
        isRunning = true
        #if DEBUG
        // Debug builds only: launch with -StampedSentryTest YES to send one test error and check the setup.
        if UserDefaults.standard.bool(forKey: "StampedSentryTest") {
            SentrySDK.capture(error: NSError(domain: "StampedSentryTest", code: 1,
                                             userInfo: [NSLocalizedDescriptionKey: "Test error from a Debug build"]))
        }
        #endif
        #endif
    }

    /// An error the app handled but wants to know about. Offline and cancelled loads are the caller's to filter out.
    static func capture(_ error: Error, context: String) {
        #if canImport(Sentry)
        guard isRunning else { return }
        SentrySDK.capture(error: error) { scope in
            if !context.isEmpty { scope.setTag(value: scrub(context), key: "context") }
        }
        #endif
    }

    private static let secrets: [(NSRegularExpression, String)] = [
        (#"[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}"#, "[email]"),
        (#"eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+(\.[A-Za-z0-9_-]+)?"#, "[token]"),
        (#"\bBearer\s+[^\s"',]+"#, "Bearer [redacted]"),
        (#"\b(token|apikey|api_key|access_token|refresh_token|password|secret)(["']?\s*[:=]\s*)["']?[^\s"'&,]+"#, "$1$2[redacted]"),
        (#"\b(sk|pk|rk)_(live|test)_[A-Za-z0-9]+"#, "[key]"),
        (#"\b[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\b"#, "[id]"),
    ].map { (try! NSRegularExpression(pattern: $0.0, options: [.caseInsensitive]), $0.1) }

    /// Cuts emails, sign-in tokens, keys, passwords and record IDs out of a message.
    static func scrub(_ text: String) -> String {
        secrets.reduce(text) { result, rule in
            rule.0.stringByReplacingMatches(in: result, range: NSRange(result.startIndex..., in: result), withTemplate: rule.1)
        }
    }

}
