//
//  ProximityManager.swift
//  Stamped!
//
//  Monitors the 20 closest unvisited landmarks using iOS geofencing.
//  iOS handles this in hardware — no GPS polling, no battery drain.
//  Sends a local notification when the user walks within 100m of a landmark.
//
//  Permissions are asked in context, one at a time, each behind a short pre-prompt sheet:
//    1. "While Using" location when a city page opens
//    2. Notifications (quiet delivery first) and "Always" location after the first stamp
//  Everything keeps working with "While Using" only; "Always" just lets alerts arrive in the background.
//

import CoreLocation
import UserNotifications
import SwiftUI
import Combine

@MainActor
final class ProximityManager: NSObject, ObservableObject {
    static let shared = ProximityManager()

    // Non-nil when the user is standing within 100m of a landmark they haven't visited
    @Published var nearbyBuilding: Building? = nil
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    /// The notification setting, refreshed when a city page opens and when the app returns from Settings
    @Published var notificationStatus: UNAuthorizationStatus = .notDetermined
    /// The pre-prompt sheet to show, if any. Set by the manager, cleared when the person answers.
    @Published var pendingPrompt: PermissionAsk? = nil

    /// A permission the app explains before the system alert appears
    enum PermissionAsk: String, Identifiable {
        case location, always
        var id: String { rawValue }
    }

    /// How long "Not now" holds off asking again
    static let snoozeDays = 7
    private static let alwaysAskedKey = "perm_always_asked"
    private static func snoozeKey(_ ask: PermissionAsk) -> String { "perm_snooze_until_\(ask.rawValue)" }
    static let bannerSnoozeKey = "perm_banner_snooze_until"

    /// The last city's landmarks, so monitoring can start once "While Using" is granted
    private var lastBuildings: [Building] = []
    private var lastVisitedIDs: Set<String> = []

    private let locationManager = CLLocationManager()
    // Maps region identifier (building.id) → Building so delegate callbacks can look up the name
    private var monitoredBuildings: [String: Building] = [:]
    private override init() {
        super.init()
        locationManager.delegate = self
        authorizationStatus = locationManager.authorizationStatus
    }

    // MARK: - Permissions

    private var isUITesting: Bool { ProcessInfo.processInfo.arguments.contains("-UITesting") }

    private func isSnoozed(_ key: String) -> Bool {
        guard let until = UserDefaults.standard.object(forKey: key) as? Date else { return false }
        return until > Date()
    }

    /// "Not now": don't ask again for a week
    static func snooze(key: String) {
        let until = Calendar.current.date(byAdding: .day, value: snoozeDays, to: Date()) ?? Date()
        UserDefaults.standard.set(until, forKey: key)
    }

    var isLocationDenied: Bool { authorizationStatus == .denied || authorizationStatus == .restricted }
    var isLocationGranted: Bool {
        #if os(macOS)
        return authorizationStatus == .authorizedAlways || authorizationStatus == .authorized
        #else
        return authorizationStatus == .authorizedWhenInUse || authorizationStatus == .authorizedAlways
        #endif
    }

    /// While-using only: the moment to offer "Always" (never on Mac, which has no While Using)
    private var isWhenInUseOnly: Bool {
        #if os(macOS)
        return false
        #else
        return authorizationStatus == .authorizedWhenInUse
        #endif
    }

    func refreshNotificationStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            let status = settings.authorizationStatus
            Task { @MainActor in self.notificationStatus = status }
        }
    }

    /// Opening a city page: explain "While Using" location first, never the system alert cold.
    /// People who already answered see nothing; iOS skips prompts that were already shown.
    private func askForLocationIfNeeded() {
        guard !isUITesting, pendingPrompt == nil,
              authorizationStatus == .notDetermined,
              !isSnoozed(Self.snoozeKey(.location)) else { return }
        pendingPrompt = .location
    }

    /// Called after the person stamps a landmark: the moment they have seen what Stamped does.
    /// Notifications are requested provisionally (they arrive quietly, no system alert), and the
    /// "Always" upgrade is explained first so alerts can arrive when the app is closed.
    func personDidStamp() {
        #if !os(visionOS)
        guard !isUITesting else { return }
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            let status = settings.authorizationStatus
            Task { @MainActor in
                self.notificationStatus = status
                if status == .notDetermined {
                    UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .provisional]) { _, _ in
                        self.refreshNotificationStatus()
                    }
                }
                if self.isWhenInUseOnly,
                   self.pendingPrompt == nil,
                   !UserDefaults.standard.bool(forKey: Self.alwaysAskedKey),
                   !self.isSnoozed(Self.snoozeKey(.always)) {
                    self.pendingPrompt = .always
                }
            }
        }
        #endif
    }

    /// "Allow" on the pre-prompt: now the system alert appears
    func confirm(_ ask: PermissionAsk) {
        pendingPrompt = nil
        #if !os(visionOS)
        switch ask {
        case .location:
            locationManager.requestWhenInUseAuthorization()
        case .always:
            UserDefaults.standard.set(true, forKey: Self.alwaysAskedKey)
            locationManager.requestAlwaysAuthorization()
        }
        #endif
    }

    /// "Not now": hold off for a week
    func decline(_ ask: PermissionAsk) {
        pendingPrompt = nil
        Self.snooze(key: Self.snoozeKey(ask))
    }


    // MARK: - Start monitoring a city's buildings

    func startMonitoring(buildings: [Building], visitedIDs: Set<String>, userLocation: CLLocation? = nil) {
        #if !os(visionOS)
        lastBuildings = buildings
        lastVisitedIDs = visitedIDs
        refreshNotificationStatus()
        askForLocationIfNeeded()

        // Clear any previously monitored regions
        for region in locationManager.monitoredRegions {
            locationManager.stopMonitoring(for: region)
        }
        monitoredBuildings.removeAll()
        nearbyBuilding = nil

        // Only buildings with coordinates that the user hasn't visited yet
        let candidates = buildings.filter {
            $0.latitude != nil && $0.longitude != nil && !visitedIDs.contains($0.id)
        }

        // iOS limit is 20 regions. If we have a user location, pick the 20 closest.
        // Otherwise just take the first 20.
        let toMonitor: [Building]
        if let userLoc = userLocation {
            toMonitor = Array(
                candidates.sorted {
                    let a = CLLocation(latitude: $0.latitude!, longitude: $0.longitude!)
                    let b = CLLocation(latitude: $1.latitude!, longitude: $1.longitude!)
                    return userLoc.distance(from: a) < userLoc.distance(from: b)
                }
                .prefix(20)
            )
        } else {
            toMonitor = Array(candidates.prefix(20))
        }

        for building in toMonitor {
            guard let lat = building.latitude, let lon = building.longitude else { continue }
            let center = CLLocationCoordinate2D(latitude: lat, longitude: lon)
            let region = CLCircularRegion(center: center, radius: 100, identifier: building.id)
            region.notifyOnEntry = true
            region.notifyOnExit = false
            locationManager.startMonitoring(for: region)
            monitoredBuildings[building.id] = building
        }

        print("[Proximity] Monitoring \(toMonitor.count) landmarks")
        #endif
    }

    func stopMonitoring() {
        #if !os(visionOS)
        for region in locationManager.monitoredRegions {
            locationManager.stopMonitoring(for: region)
        }
        #endif
        monitoredBuildings.removeAll()
        nearbyBuilding = nil
    }

    // MARK: - Notification

    private func sendNearbyNotification(for building: Building) {
        let content = UNMutableNotificationContent()
        content.title = String(localized: "notification.nearby.title")
        content.body = String(format: String(localized: "notification.nearby.body"), building.displayName)
        content.sound = .default

        let request = UNNotificationRequest(
            identifier: "proximity_\(building.id)",
            content: content,
            trigger: nil // fire immediately
        )
        UNUserNotificationCenter.current().add(request)
    }
}

// MARK: - CLLocationManagerDelegate

extension ProximityManager: CLLocationManagerDelegate {

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            let wasGranted = self.isLocationGranted
            self.authorizationStatus = status
            // "While Using" just granted: start watching the city that is open
            if !wasGranted, self.isLocationGranted, !self.lastBuildings.isEmpty {
                self.startMonitoring(buildings: self.lastBuildings, visitedIDs: self.lastVisitedIDs)
            }
        }
    }

    #if !os(visionOS)
    nonisolated func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {
        Task { @MainActor in
            guard let building = self.monitoredBuildings[region.identifier] else { return }
            self.nearbyBuilding = building
            self.sendNearbyNotification(for: building)
            print("[Proximity] Entered region: \(building.displayName)")
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didExitRegion region: CLRegion) {
        Task { @MainActor in
            if self.nearbyBuilding?.id == region.identifier {
                self.nearbyBuilding = nil
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, monitoringDidFailFor region: CLRegion?, withError error: Error) {
        print("[Proximity] Monitoring failed for \(region?.identifier ?? "unknown"): \(error.localizedDescription)")
    }
    #endif
}
