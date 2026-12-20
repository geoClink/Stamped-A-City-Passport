//
//  ScanNudgeSheet.swift
//  Stamped! A City Passport
//
//  Shown after a user stamps a building that has no community 3D scan yet.
//

#if os(iOS)
import SwiftUI
import RealityKit

struct ScanNudgeSheet: View {
    let building: Building
    let cityName: String
    let onScanNow: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        // Fits the short sheet at normal text sizes; scrolls when large text makes it taller
        ViewThatFits(in: .vertical) {
            content
            ScrollView { content }
        }
        // A fixed 420 pt sheet would cut off large text, so accessibility sizes get the full height
        .presentationDetents(dynamicTypeSize.isAccessibilitySize
                             ? Set([PresentationDetent.large])
                             : Set([PresentationDetent.height(420)]))
        .presentationDragIndicator(.hidden)
    }

    private var content: some View {
        VStack(spacing: DS.Space.none) {
            // Handle
            Capsule()
                .fill(Color.secondary.opacity(DS.Opacity.o40))
                .frame(width: DS.Size.s36, height: DS.Size.s4)
                .padding(.top, DS.Space.m)
                .padding(.bottom, DS.Space.xl)
                .accessibilityHidden(true)

            Image(systemName: "camera.viewfinder")
                .dsSymbolFont(DS.SymbolSize.xxl)
                .foregroundStyle(Color.adventureOrange)
                .padding(.bottom, DS.Space.l)
                .accessibilityHidden(true)

            Text("Help Build \(cityName) in 3D")
                .font(.title3.bold())
                .multilineTextAlignment(.center)
                .accessibilityAddTraits(.isHeader)

            Text("\(building.displayName) doesn't have a community 3D scan yet. If you're nearby, take 20–40 photos and we'll build the model — it'll appear for every Stamped user who explores this city.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, DS.Space.xlPlus)
                .padding(.top, DS.Space.s)

            VStack(spacing: DS.Space.m) {
                Button {
                    dismiss()
                    onScanNow()
                } label: {
                    Label("Scan This Building", systemImage: "camera.viewfinder")
                        .font(.headline.bold())
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, DS.Space.l)
                        .background(Color.adventureOrange)
                        .clipShape(RoundedRectangle(cornerRadius: DS.Radius.card))
                }

                Button {
                    dismiss()
                } label: {
                    Text("Maybe Later")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, DS.Space.mPlus)
                }
            }
            .padding(.horizontal, DS.Space.xl)
            .padding(.top, DS.Space.xlPlus)
            .padding(.bottom, DS.Space.l)
        }
    }
}
#endif
