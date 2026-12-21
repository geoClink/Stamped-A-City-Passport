//
//  TipJarView.swift
//  Stamped! A City Passport
//
//  "Support Stamped!": a note from George and three tip buttons (in-app purchases).
//  Opened from Settings on iPhone, iPad and Mac, and from the city list on Vision Pro.
//

import StoreKit
import SwiftUI

struct TipJarView: View {
    /// @Observable store: SwiftUI redraws when the properties read below change
    private let store = TipJarStore.shared
    /// Shows Apple's payment sheet for a product (see TipJarStore.buy)
    @Environment(\.purchase) private var purchase
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// The heart grows with the text instead of staying 56 points
    @ScaledMetric(relativeTo: .largeTitle) private var heartSize: CGFloat = 56

    var body: some View {
        ScrollView {
            VStack(spacing: DS.Space.xl) {
                header
                statusMessage
                tipSection
                Text("Payments go through your Apple Account. Tips are one-time and don't renew.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(DS.Space.xl)
            .frame(maxWidth: DS.Size.s520)
            .frame(maxWidth: .infinity)
        }
        .navigationTitle("Support Stamped!")
        .task {
            store.resetMessage()
            await store.loadTips()
        }
        // The status card appears without moving VoiceOver's focus, so read it out
        .onChange(of: store.purchaseState) { _, newState in
            if let message = announcement(for: newState) {
                AccessibilityNotification.Announcement(message).post()
            }
        }
    }

    /// What VoiceOver says when a purchase finishes (same words as the status card)
    private func announcement(for state: TipJarStore.PurchaseState) -> String? {
        switch state {
        case .thanks:
            return String(localized: "Thank you!") + " " + String(localized: "Your tip means a lot. It helps bring the next city to Stamped!")
        case .pending:
            return String(localized: "Waiting for approval") + " " + String(localized: "Your tip will go through once a family organizer approves it.")
        case .cancelled:
            return String(localized: "No worries, the tip was cancelled. You weren't charged.")
        case .failed:
            return String(localized: "That tip didn't go through. Please try again.")
        case .idle, .purchasing:
            return nil
        }
    }

    // MARK: - Pieces

    private var header: some View {
        VStack(spacing: DS.Space.m) {
            Image(systemName: "heart.circle.fill")
                .font(.system(size: heartSize))
                .foregroundStyle(.tint)
                .accessibilityHidden(true)
            Text("Hi, I'm George! I make Stamped! on my own as an indie developer. The app is free, and tips help me keep adding new cities and landmarks.")
                .multilineTextAlignment(.center)
            Text("Tips are just a thank-you. They don't unlock anything, and everything in the app stays free.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    /// Thank-you, Ask to Buy, cancelled or failed: one short card after a purchase
    @ViewBuilder
    private var statusMessage: some View {
        switch store.purchaseState {
        case .thanks:
            StatusCard(icon: "heart.fill", title: "Thank you!",
                       message: "Your tip means a lot. It helps bring the next city to Stamped!")
        case .pending:
            StatusCard(icon: "hourglass", title: "Waiting for approval",
                       message: "Your tip will go through once a family organizer approves it.")
        case .cancelled:
            StatusCard(icon: "xmark.circle", title: nil,
                       message: "No worries, the tip was cancelled. You weren't charged.")
        case .failed:
            StatusCard(icon: "exclamationmark.triangle", title: nil,
                       message: "That tip didn't go through. Please try again.")
        case .idle, .purchasing:
            EmptyView()
        }
    }

    @ViewBuilder
    private var tipSection: some View {
        switch store.loadState {
        case .loading:
            DSLoadingRow(text: "Loading tips…", layout: .rows(3))
                .padding(DS.Space.l)
        case .unavailable:
            VStack(spacing: DS.Space.m) {
                Text("Tips aren't available right now")
                    .font(.headline)
                Text("Please check your connection and try again later.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Button("Try Again") {
                    Task { await store.loadTips() }
                }
                .buttonStyle(.bordered)
            }
            .padding()
        case .ready:
            VStack(spacing: DS.Space.m) {
                ForEach(store.tips) { product in
                    tipButton(for: product)
                }
            }
        }
    }

    private func tipButton(for product: Product) -> some View {
        let isBuyingThis = store.purchaseState == .purchasing(product.id)
        let isBuyingAny: Bool = {
            if case .purchasing = store.purchaseState { return true }
            return false
        }()

        return Button {
            Task { await store.buy(product, using: purchase) }
        } label: {
            // Name and price side by side; stacked at accessibility sizes so neither gets cut off
            let layout = dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: DS.Space.xs))
                : AnyLayout(HStackLayout())
            layout {
                Text(tipName(for: product))
                    .fontWeight(.semibold)
                if !dynamicTypeSize.isAccessibilitySize { Spacer() }
                // Localized price from the App Store (never hard-coded). While buying, a spinner
                // takes its place at the same size, so the button doesn't change width.
                Text(product.displayPrice)
                    .fontWeight(.bold)
                    .monospacedDigit()
                    .dsLoading(isBuyingThis)
            }
            .padding(.vertical, DS.Space.s)
            .frame(maxWidth: .infinity, alignment: dynamicTypeSize.isAccessibilitySize ? .leading : .center)
        }
        .buttonStyle(.bordered)
        .disabled(isBuyingAny)
        // VoiceOver hears the name and price from the label; while buying, say so
        .accessibilityValue(isBuyingThis ? Text("Purchasing") : Text(verbatim: ""))
    }

    /// The app's own translated name for each tip, so it doesn't depend on App Store Connect
    private func tipName(for product: Product) -> LocalizedStringKey {
        switch product.id {
        case TipJarStore.TipID.small: return "Small Tip"
        case TipJarStore.TipID.medium: return "Medium Tip"
        case TipJarStore.TipID.large: return "Large Tip"
        default: return LocalizedStringKey(product.displayName)
        }
    }
}

// MARK: - Status card

private struct StatusCard: View {
    let icon: String
    let title: LocalizedStringKey?
    let message: LocalizedStringKey

    var body: some View {
        HStack(alignment: .top, spacing: DS.Space.m) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(.tint)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: DS.Space.xs) {
                if let title {
                    Text(title).font(.headline)
                }
                Text(message)
                    .font(.subheadline)
            }
            Spacer(minLength: 0)
        }
        .padding()
        .background(.tint.opacity(DS.Opacity.o12), in: RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack { TipJarView() }
}
