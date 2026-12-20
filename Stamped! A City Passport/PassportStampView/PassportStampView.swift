//
//  SwiftUIView.swift
//  Stamped!
//
//  Created by George Clinkscales on 1/27/26.
//

import SwiftUI

// MARK: - Passport Stamp View
struct PassportStampView: View {
    let cityName: String
    let dateCompleted: String
    let funFact: String
    var isHighContrast: Bool = false
    /// False for a still picture (the share card): ImageRenderer never runs onAppear,
    /// so the stamp would stay at its starting opacity of 0
    var animatesIn: Bool = true
    /// False when dateCompleted is decoration (the gallery's "OFFICIAL"), so VoiceOver skips it
    var speaksDate: Bool = true
    
    @Environment(\.accessibilityReduceMotion) var reduceMotion
    @Environment(\.colorSchemeContrast) var systemContrast
    @Environment(\.colorScheme) var colorScheme


    @ScaledMetric(relativeTo: .body) var iconSize: CGFloat = 60
    @State var internalScale: CGFloat = 1.0
    @State var internalOpacity: Double = 0.0

    /// Campus stamps are inked in the school's color; city stamps in the app's orange.
    var stampColor: Color {
        if isHighContrast { return Color.primary }
        let campus = CityLocation.City(rawValue: cityName)
        return campus?.stampColor(darkMode: colorScheme == .dark) ?? DS.Palette.accent
    }
    
    var body: some View {
        VStack(spacing: DS.Space.l) {
            sealHeader
            cityInfoSection
            
            Divider()
                .background(stampColor.opacity(isHighContrast ? 1.0 : DS.Opacity.o30))
                .padding(.horizontal, DS.Space.l)
            
            funFactSection
        }
        .padding(DS.Space.xl)
        .frame(maxWidth: DS.Size.s350)
        .frame(minHeight: DS.Size.s250)
        .background(
            RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                .strokeBorder(stampColor, style: StrokeStyle(lineWidth: isHighContrast ? 3 : 2, dash: [6]))
        )
        .background(
            RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                .fill(Color(.systemBackground))
        )
        // Subtle tilt for a "hand-stamped" look, disabled in reduce motion
        .rotationEffect(.degrees(reduceMotion ? 0 : -3))
        .scaleEffect(animatesIn ? internalScale : 1)
        .opacity(animatesIn ? internalOpacity : 1)
        // Kept on purpose: the stamp is a sheet of paper lifted off the page, not an ordinary card
        .shadow(color: .black.opacity(isHighContrast ? 0 : DS.Opacity.o10), radius: 10, x: 0, y: 5)
        .accessibilityElement(children: .combine)
        // The translated stamp.accessibility keys; the English sentences had no translations
        .accessibilityLabel(L.Stamp.accessibilityLabel(cityName))
        .accessibilityValue(speaksDate
            ? Text(L.Stamp.accessibilityValue(date: dateCompleted, fact: funFact))
            : Text("Did you know? \(funFact)"))
        .onAppear(perform: handleAppearance)
    }
}
