//
//  Stamped__A_City_PassportApp.swift
//  Stamped! A City Passport
//
//  Created by George Clinkscales on 2/25/26.
//

import SwiftUI
import Foundation
import CoreSpotlight


// MARK: - ORIENTATION MANAGER
#if os(iOS)
class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        // iPad turns to any orientation (and resizes in Split View / Stage Manager); iPhone stays portrait
        if UIDevice.current.userInterfaceIdiom == .pad {
            return .all
        } else {
            return .portrait
        }
    }
}
#endif

@main
struct GlobalDiscoveryApp: App {
    #if os(iOS)
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    #endif
    
    @AppStorage("hasSeenOnboarding") var hasSeenOnboarding: Bool = false
    @StateObject private var navManager = NavigationManager.shared

    init() {
        // Crash reports go out only when this build was given a Sentry key (Config.xcconfig)
        CrashReports.start()
        // Finish any tip that completed while the app was closed (or after Ask to Buy)
        TipJarStore.shared.listenForTransactions()
    }
    
    var body: some Scene {
        // The id lets File > New Window (Option-Command-N on the Mac) open another one
        WindowGroup(id: StampedCommands.mainWindowID) {
            ZStack {
                if hasSeenOnboarding {
                    CityListView()
                        .environmentObject(navManager)
                        .transition(.asymmetric(
                            insertion: .move(edge: .trailing).combined(with: .opacity),
                            removal: .opacity
                        ))
                } else {
                    OnboardingView()
                        .environmentObject(navManager)
                        .transition(.opacity)
                }
            }
            .animation(DS.Motion.Spring.r70d85, value: hasSeenOnboarding)
            // Finishing a city or campus is when to ask for an App Store rating
            .reviewPromptAfterCompletingCity()
            .tipPromptAfterStamps()
            .task {
                SpotlightManager.indexAll(cities: CityLocation.City.allCases)
                #if os(iOS)
                // The Landmark of the day widget's next 30 days, when it's running short
                await LandmarkOfDayWriter.refreshIfNeeded()
                // The stamps widget's landmark names, for stamps saved by older versions
                GlobalProgressManager.shared.saveWidgetLandmarksIfMissing()
                #endif
            }
            .onContinueUserActivity(CSSearchableItemActionType) { activity in
                if let city = SpotlightManager.city(from: activity) {
                    navManager.spotlightCity = city
                }
            }
            // Links to a city or campus page on the Stamped! website open it here
            .onOpenURL { url in
                // The Landmark of the day widget: the city opens first, then its page opens the landmark
                if let request = WebLinkRouter.landmark(from: url) {
                    navManager.landmarkRequest = request
                    navManager.spotlightCity = request.city
                } else if let city = WebLinkRouter.city(from: url) {
                    navManager.spotlightCity = city
                }
            }
            #if os(macOS)
            .frame(minWidth: DS.Size.s960, minHeight: DS.Size.s640)
            // The app's buttons draw their own circles, capsules and cards (designed for iOS);
            // without this the Mac adds its gray push-button bezel around every one of them
            .buttonStyle(.borderless)
            #endif
        }
        #if os(macOS)
        .defaultSize(width: 1440, height: 900)
        .windowToolbarStyle(.unified)
        .commands {
            SidebarCommands()
            InspectorCommands()
        }
        #endif
        // Menu bar and keyboard shortcuts, on the Mac and on iPad with a keyboard
        .commands {
            StampedCommands(navManager: navManager)
        }

        #if os(macOS)
        // World Map, My Journey, trips, the quiz...: their own windows on the Mac, not sheets
        MacPanelWindows(navManager: navManager)
        #endif
    }
}
