//
//  NetworkStatus.swift
//  Stamped! A City Passport
//
//  Whether the device is online, so a failed load can say "You're offline" instead of
//  "nothing found" (section 8 standard: error and offline states, 2026-12-21).
//

import Foundation
import Network
import Combine

final class NetworkStatus: ObservableObject {
    static let shared = NetworkStatus()

    @Published private(set) var isOnline = true
    private let monitor = NWPathMonitor()

    private init() {
        monitor.pathUpdateHandler = { [weak self] path in
            let online = path.status == .satisfied
            DispatchQueue.main.async { self?.isOnline = online }
        }
        monitor.start(queue: DispatchQueue(label: "Stamped.NetworkStatus"))
    }
}
