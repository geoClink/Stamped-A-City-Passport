//
//  PermissionPromptViews.swift
//  Stamped! A City Passport
//
//  The friendly pre-prompt shown before a system permission alert, and the small banner
//  that explains what is missing (with an Open Settings button) after someone said no.
//

import SwiftUI
import UserNotifications

/// Explains what the person gets, then "Allow" opens the system alert and "Not now" waits a week
struct PermissionPromptSheet: View {
    let ask: ProximityManager.PermissionAsk
    @AppStorage("high_contrast_mode") private var appHighContrast = false

    private var symbol: String {
        switch ask {
        case .location: return "location.fill"
        case .always: return "bell.badge.fill"
        }
    }

    private var title: LocalizedStringKey {
        switch ask {
        case .location: return "perm.location.title"
        case .always: return "perm.always.title"
        }
    }

    private var message: LocalizedStringKey {
        switch ask {
        case .location: return "perm.location.message"
        case .always: return "perm.always.message"
        }
    }

    var body: some View {
        VStack(spacing: DS.Space.l) {
            Image(systemName: symbol)
                .font(.system(size: DS.SymbolSize.xl))
                .foregroundStyle(DS.Palette.accent)
                .accessibilityHidden(true)
            Text(title)
                .font(.title3.weight(.bold))
                .multilineTextAlignment(.center)
            Text(message)
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            VStack(spacing: DS.Space.s) {
                Button("perm.allow") { ProximityManager.shared.confirm(ask) }
                    .buttonStyle(DSPrimaryButtonStyle(isHighContrast: appHighContrast))
                Button("perm.notNow") { ProximityManager.shared.decline(ask) }
                    .font(.body)
                    .frame(minHeight: DS.Size.tapTarget)
            }
            Text("perm.reminder")
                .font(DS.Typography.fineprint)
                .foregroundStyle(.secondary)
        }
        .padding(DS.Space.xl)
        .presentationDetents([.medium])
        .interactiveDismissDisabled()
    }
}

/// Shown on the city page when location (or notifications) are off, with a way to fix it
struct PermissionBanner: View {
    @ObservedObject private var proximity = ProximityManager.shared
    @AppStorage(ProximityManager.bannerSnoozeKey) private var snoozedUntil: Double = 0
    @Environment(\.openURL) private var openURL

    private enum Missing { case location, notifications }

    private var missing: Missing? {
        if proximity.isLocationDenied { return .location }
        if proximity.isLocationGranted && proximity.notificationStatus == .denied { return .notifications }
        return nil
    }

    /// The app's own page in Settings (iPhone, iPad, Vision Pro); Privacy & Security on Mac
    static var settingsURL: URL? {
        #if os(macOS)
        return URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_LocationServices")
        #else
        return URL(string: UIApplication.openSettingsURLString)
        #endif
    }

    var body: some View {
        if let missing, snoozedUntil < Date().timeIntervalSince1970 {
            HStack(alignment: .top, spacing: DS.Space.m) {
                Image(systemName: missing == .location ? "location.slash.fill" : "bell.slash.fill")
                    .font(.subheadline)
                    .foregroundStyle(DS.Palette.accent)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: DS.Space.xs) {
                    Text(missing == .location ? "perm.banner.location" : "perm.banner.notifications")
                        .font(.subheadline)
                        .fixedSize(horizontal: false, vertical: true)
                    Button("perm.openSettings") {
                        if let url = Self.settingsURL { openURL(url) }
                    }
                    .font(.subheadline.weight(.semibold))
                }
                Spacer(minLength: 0)
                Button {
                    let until = Calendar.current.date(byAdding: .day, value: ProximityManager.snoozeDays, to: Date()) ?? Date()
                    snoozedUntil = until.timeIntervalSince1970
                } label: {
                    Image(systemName: "xmark")
                        .font(.footnote.weight(.bold))
                        .frame(width: DS.Size.tapTarget, height: DS.Size.tapTarget)
                        .contentShape(Rectangle())
                }
                // Keeps the full tap target while the x lines up with the first line of text
                .padding(.top, -DS.Space.m)
                .padding(.trailing, -DS.Space.m)
                .foregroundStyle(.secondary)
                .accessibilityLabel(Text("perm.banner.dismiss"))
            }
            // The same card as the tiles above it: 16 pt padding on every side
            .dsCard()
            .dsPageMargin()
        }
    }
}
