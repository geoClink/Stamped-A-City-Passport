//
//  Design.swift
//  Stamped! A City Passport
//
//  The app's design system in code: one spacing scale, three corner radii, the
//  colors and the shared pieces (card, section header, stat chip) every screen
//  builds from. DESIGN_STYLE_GUIDE.md explains the reasoning; this file is the
//  source of truth for the numbers, so screens don't each pick their own.
//

import SwiftUI

enum DS {
    /// A 4-point spacing scale. Page edges use `page`, gaps between sections `section`.
    /// The half steps (xsPlus, sPlus, mPlus, lPlus, xlPlus) are for tight rows and
    /// controls; prefer the whole steps for new layouts.
    enum Space {
        /// Stacks whose children touch (dividers, timeline rails)
        static let none: CGFloat = 0
        /// A one-point nudge: a subtitle tucked under its title
        static let hairline: CGFloat = 1
        static let xxs: CGFloat = 2
        /// Line gap inside a dense caption block
        static let micro: CGFloat = 3
        static let xs: CGFloat = 4
        static let xsPlus: CGFloat = 6
        static let s: CGFloat = 8
        static let sPlus: CGFloat = 10
        static let m: CGFloat = 12
        static let mPlus: CGFloat = 14
        static let l: CGFloat = 16
        static let lPlus: CGFloat = 18
        /// Wide-screen and sheet side margins
        static let gutter: CGFloat = 20
        static let xl: CGFloat = 24
        static let xlPlus: CGFloat = 28
        static let section: CGFloat = 32
        /// Empty states and hero blocks: room around a big icon
        static let hero: CGFloat = 40
        static let xxxl: CGFloat = 48
        /// Divider inset that lines up with text after a row's leading icon
        static let rowIndent: CGFloat = 60
        /// Left and right edge of every screen's content
        static let page: CGFloat = 16

        /// The margin iOS gives its own bars and lists on this device; `page` when it can't tell
        @MainActor static var systemPageMargin: CGFloat {
            #if canImport(UIKit)
            let root = UIApplication.shared.connectedScenes
                .compactMap { ($0 as? UIWindowScene)?.keyWindow?.rootViewController }
                .first
            if let leading = root?.systemMinimumLayoutMargins.leading, leading > 0 { return leading }
            #endif
            return page
        }
    }

    /// Fixed sizes that aren't spacing
    enum Size {
        /// Apple's smallest comfortable tap target
        static let tapTarget: CGFloat = 44
        /// Fixed frame sizes in points (s28 = 28 pt; s0_01 = 0.01 pt). One per value for now, the same numbers
        /// the screens used before; merging them into a shorter scale is a later, visible change.
        static let s0_01: CGFloat = 0.01
        static let s1: CGFloat = 1
        static let s2: CGFloat = 2
        static let s4: CGFloat = 4
        static let s6: CGFloat = 6
        static let s8: CGFloat = 8
        static let s10: CGFloat = 10
        static let s12: CGFloat = 12
        static let s14: CGFloat = 14
        static let s16: CGFloat = 16
        static let s18: CGFloat = 18
        static let s20: CGFloat = 20
        static let s24: CGFloat = 24
        static let s26: CGFloat = 26
        static let s28: CGFloat = 28
        static let s30: CGFloat = 30
        static let s32: CGFloat = 32
        static let s34: CGFloat = 34
        static let s36: CGFloat = 36
        static let s40: CGFloat = 40
        static let s48: CGFloat = 48
        static let s50: CGFloat = 50
        static let s52: CGFloat = 52
        static let s56: CGFloat = 56
        static let s60: CGFloat = 60
        static let s70: CGFloat = 70
        static let s72: CGFloat = 72
        static let s80: CGFloat = 80
        static let s90: CGFloat = 90
        static let s96: CGFloat = 96
        static let s110: CGFloat = 110
        static let s112: CGFloat = 112
        static let s120: CGFloat = 120
        static let s124: CGFloat = 124
        static let s138: CGFloat = 138
        static let s140: CGFloat = 140
        static let s160: CGFloat = 160
        static let s180: CGFloat = 180
        static let s200: CGFloat = 200
        static let s220: CGFloat = 220
        static let s240: CGFloat = 240
        static let s250: CGFloat = 250
        static let s300: CGFloat = 300
        static let s320: CGFloat = 320
        static let s340: CGFloat = 340
        static let s350: CGFloat = 350
        static let s380: CGFloat = 380
        static let s400: CGFloat = 400
        static let s420: CGFloat = 420
        static let s440: CGFloat = 440
        static let s450: CGFloat = 450
        static let s460: CGFloat = 460
        static let s480: CGFloat = 480
        static let s500: CGFloat = 500
        static let s520: CGFloat = 520
        static let s560: CGFloat = 560
        static let s600: CGFloat = 600
        static let s620: CGFloat = 620
        static let s640: CGFloat = 640
        static let s660: CGFloat = 660
        static let s680: CGFloat = 680
        static let s700: CGFloat = 700
        static let s720: CGFloat = 720
        static let s760: CGFloat = 760
        static let s800: CGFloat = 800
        static let s820: CGFloat = 820
        static let s850: CGFloat = 850
        static let s860: CGFloat = 860
        static let s900: CGFloat = 900
        static let s960: CGFloat = 960
        static let s1280: CGFloat = 1280
    }

    /// Corner radii. small, card and large are the main three; the rest are for
    /// specific controls (tags, pills, buttons).
    enum Radius {
        /// Square corners (high contrast)
        static let none: CGFloat = 0
        /// Tags and tiny badges
        static let tiny: CGFloat = 4
        static let compact: CGFloat = 6
        /// Inline chips and thumbnails inside a card
        static let chip: CGFloat = 8
        static let small: CGFloat = 10
        static let medium: CGFloat = 12
        static let card: CGFloat = 16
        static let tile: CGFloat = 18
        /// Capsule-like buttons
        static let pill: CGFloat = 20
        static let button: CGFloat = 22
        static let large: CGFloat = 24
        /// Big rounded panels (the onboarding and celebration sheets)
        static let xl: CGFloat = 30
        static let xxl: CGFloat = 40
    }

    /// Point sizes for SF Symbols and big glyphs, used through `.dsSymbolFont(_:)` so they
    /// still scale with Dynamic Type. Text uses the system text styles or `Typography`.
    enum SymbolSize {
        static let tiny: CGFloat = 10
        static let small: CGFloat = 12
        static let compact: CGFloat = 13
        static let body: CGFloat = 14
        static let medium: CGFloat = 18
        static let large: CGFloat = 20
        static let xl: CGFloat = 40
        static let xxl: CGFloat = 52
        static let xxlPlus: CGFloat = 54
        static let hero: CGFloat = 60
        static let jumbo: CGFloat = 64
        static let display: CGFloat = 80
        static let giant: CGFloat = 120
    }

    /// The one way to play haptics; respects the Haptics setting. `HapticManager` is the engine.
    enum Haptics {
        @MainActor static func play(_ moment: HapticMoment) {
            HapticManager.shared.trigger(moment)
        }
    }

    /// Colors with a single job each (see "Color Rules" in the style guide).
    enum Palette {
        /// Actions, progress, stamps
        static let accent = Color.adventureOrange
        /// Want to Visit only
        static let wishlist = Color.pink
        /// Mastery and full completion only
        static let gold = Color(red: 0.85, green: 0.65, blue: 0.13)
        /// The lighter end of the celebration gradient (#FF8A57), always paired with `accent`
        static let warm = Color(red: 0xFF / 255, green: 0x8A / 255, blue: 0x57 / 255)
        #if os(visionOS)
        /// On visionOS cards sit on window glass: a light lift reads as a platter, where the
        /// grouped gray drew opaque dark boxes
        static let cardBackground = Color.white.opacity(DS.Opacity.o8)
        #else
        static let cardBackground = Color(UIColor.secondarySystemGroupedBackground)
        #endif
        static let pageBackground = Color(UIColor.systemGroupedBackground)
        /// Boxes inside a card (a timeline tile, a stat cell): a faint tint, never a second card color
        static let insetFill = Color.primary.opacity(DS.Opacity.o5)
    }

    /// Five text roles beyond the system styles. Screens use these instead of picking sizes.
    /// All scale with Dynamic Type.
    enum Typography {
        /// City and landmark names, passport headings: the serif display face
        static func display(_ style: Font.TextStyle = .title) -> Font {
            .system(style, design: .serif).weight(.bold)
        }
        /// Card titles
        static let cardTitle = Font.headline
        /// Tracked uppercase labels (section headers, eyebrow tags). Use with `.tracking(1.2)`.
        static let label = Font.footnote.weight(.bold)
        /// Numbers, dates, progress, dossier metadata: the only monospaced role
        static let data = Font.caption.monospaced().weight(.bold)
        /// Source notes and fine print under a section
        static let fineprint = Font.caption2
    }

    /// Three heights of shadow. Cards stay flat; shadows are for things that float over a map or photo.
    enum Shadow {
        /// Map pins and labels: a tight edge so they read over satellite imagery
        case pin
        /// Floating controls and cards over the map
        case floating
        /// A stamp or photo lifted off the page
        case lifted

        var color: Color {
            switch self {
            case .pin: .black.opacity(DS.Opacity.o30)
            case .floating: .black.opacity(DS.Opacity.o15)
            case .lifted: .black.opacity(DS.Opacity.o20)
            }
        }
        var radius: CGFloat {
            switch self {
            case .pin: 2
            case .floating: 12
            case .lifted: 20
            }
        }
        var y: CGFloat {
            switch self {
            case .pin: 1
            case .floating: 4
            case .lifted: 10
            }
        }
    }

    /// The app's animation timings, so motion feels the same on every screen.
    enum Motion {
        /// Taps, toggles and cards appearing: quick with a little give
        static let snappy = Animation.spring(response: 0.35, dampingFraction: 0.8)
        /// Larger moves, like a sheet's content or a celebration settling
        static let gentle = Animation.spring(response: 0.6, dampingFraction: 0.8)
        /// Expanding or collapsing text and small state changes
        static let quick = Animation.easeInOut(duration: 0.2)
        /// Content fading in once it has loaded
        static let fadeIn = Animation.easeIn(duration: 0.2)
        /// SwiftUI's default curve: what a bare `withAnimation { }` plays
        static let standard = Animation.default
        /// Plain ease in and out at the system length
        static let ease = Animation.easeInOut
        /// SwiftUI's built-in snappy spring (quicker and firmer than `snappy` above)
        static let systemSnappy = Animation.snappy

        /// Springs, named by response and damping (r30d70 = response 0.3 s, damping 0.7) or by length.
        /// Several are near twins; merging them is a later, visible change.
        enum Spring {
            /// SwiftUI's default spring, `.spring()`
            static let standard = Animation.spring()
            static let d30 = Animation.spring(duration: 0.3)
            static let d35 = Animation.spring(duration: 0.35)
            static let d100 = Animation.spring(duration: 1.0)
            static let r25d70 = Animation.spring(response: 0.25, dampingFraction: 0.7)
            static let r25d80 = Animation.spring(response: 0.25, dampingFraction: 0.8)
            /// Response 0.3 with the default damping
            static let r30 = Animation.spring(response: 0.3)
            static let r30d60 = Animation.spring(response: 0.3, dampingFraction: 0.6)
            static let r30d70 = Animation.spring(response: 0.3, dampingFraction: 0.7)
            static let r30d80 = Animation.spring(response: 0.3, dampingFraction: 0.8)
            static let r40d60 = Animation.spring(response: 0.4, dampingFraction: 0.6)
            static let r40d80 = Animation.spring(response: 0.4, dampingFraction: 0.8)
            static let r50d80 = Animation.spring(response: 0.5, dampingFraction: 0.8)
            static let r60d70 = Animation.spring(response: 0.6, dampingFraction: 0.7)
            static let r70d85 = Animation.spring(response: 0.7, dampingFraction: 0.85)
            /// Bouncy springs set by stiffness and damping (continent headers, the stamp landing)
            static let stiff100 = Animation.interpolatingSpring(stiffness: 100, damping: 10)
            static let stiff120 = Animation.interpolatingSpring(stiffness: 120, damping: 10)
        }

        /// Eased curves by length in hundredths of a second (out25 = ease out over 0.25 s)
        enum Ease {
            static let in30 = Animation.easeIn(duration: 0.3)
            static let out15 = Animation.easeOut(duration: 0.15)
            static let out25 = Animation.easeOut(duration: 0.25)
            static let out40 = Animation.easeOut(duration: 0.4)
            static let inOut15 = Animation.easeInOut(duration: 0.15)
            static let inOut60 = Animation.easeInOut(duration: 0.6)
            static let inOut80 = Animation.easeInOut(duration: 0.8)
            static let inOut150 = Animation.easeInOut(duration: 1.5)
            /// Slow cross-fades between historic photos
            static let inOut200 = Animation.easeInOut(duration: 2)
        }

        /// Animations that repeat until the view goes away
        enum Loop {
            /// A quick back-and-forth bounce
            static let bounce = Animation.easeInOut(duration: 0.5).repeatForever(autoreverses: true)
            /// A one-second glow in and out
            static let pulse = Animation.easeInOut(duration: 1).repeatForever(autoreverses: true)
            /// A ring spreading out from a map pin, again and again
            static let ripple = Animation.easeOut(duration: 1.4).repeatForever(autoreverses: false)
        }
    }

    /// See-through levels, by percent (o15 = 15% opaque): tints, washes, dimmed text and pressed states.
    /// Fully shown (1) and hidden (0) stay plain numbers.
    enum Opacity {
        /// Almost invisible but still takes taps
        static let hitTarget: Double = 0.001
        static let o3: Double = 0.03
        static let o5: Double = 0.05
        static let o6: Double = 0.06
        static let o7: Double = 0.07
        static let o8: Double = 0.08
        static let o10: Double = 0.1
        static let o12: Double = 0.12
        static let o15: Double = 0.15
        static let o18: Double = 0.18
        static let o20: Double = 0.2
        static let o25: Double = 0.25
        static let o30: Double = 0.3
        static let o40: Double = 0.4
        static let o45: Double = 0.45
        static let o50: Double = 0.5
        static let o55: Double = 0.55
        static let o60: Double = 0.6
        static let o70: Double = 0.7
        static let o75: Double = 0.75
        static let o80: Double = 0.8
        static let o85: Double = 0.85
        static let o88: Double = 0.88
        static let o90: Double = 0.9
        static let o92: Double = 0.92
        static let o95: Double = 0.95
    }
}

// MARK: - Card

/// The one card style: grouped background, card radius, no shadow by default.
/// In high contrast it gets a solid border instead of relying on the background.
struct DSCard: ViewModifier {
    var padding: CGFloat = DS.Space.l
    var isHighContrast = false

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                    .fill(isHighContrast ? Color(UIColor.systemBackground) : DS.Palette.cardBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                    .stroke(isHighContrast ? Color.primary : Color.clear, lineWidth: 2)
            )
    }
}

extension View {
    /// Wraps the view in the app's standard card.
    /// One of the three shadow heights. `enabled: false` drops it (high contrast uses borders instead).
    func dsShadow(_ shadow: DS.Shadow, enabled: Bool = true) -> some View {
        self.shadow(color: enabled ? shadow.color : .clear, radius: shadow.radius, x: 0, y: shadow.y)
    }

    func dsCard(padding: CGFloat = DS.Space.l, isHighContrast: Bool = false) -> some View {
        modifier(DSCard(padding: padding, isHighContrast: isHighContrast))
    }

    /// The standard left/right page margin: the same as the system's own, so page content
    /// lines up with the back button, the gear and the search bar (20 pt on big iPhones, 16 on others)
    func dsPageMargin() -> some View {
        padding(.horizontal, DS.Space.systemPageMargin)
    }

    /// A solid bar behind the status bar and the top buttons once the page scrolls under them.
    /// Put it on the page's ScrollView.
    func dsSolidTopScrollEdge() -> some View {
        modifier(DSSolidTopScrollEdge())
    }

    /// A big sheet on iPad, for a sheet that holds a whole page, a map or a picture.
    /// A plain iPad sheet is a small centered window; `.page` makes it nearly fill the screen.
    /// On iPhone a sheet already fills the screen, so nothing changes there.
    /// Put it on the sheet's content. The Mac and Vision Pro keep their own sheet sizes.
    func dsLargeSheet() -> some View {
        #if os(iOS)
        presentationSizing(.page)
        #else
        self
        #endif
    }

    /// A single photo with its caption: on iPhone it opens at 75% height (the photo, its
    /// caption and credit fit, and the page behind stays in view) and drags up to full height; a big sheet on iPad.
    func dsPhotoSheet() -> some View {
        #if os(iOS)
        presentationDetents([.fraction(0.75), .large])
            .presentationDragIndicator(.visible)
            .presentationSizing(.page)
        #else
        self
        #endif
    }
}

/// iOS 26's default "soft" scroll edge only fades content a little, so text stayed readable
/// under the clock and the floating buttons. The "hard" edge draws a solid bar, but it also
/// shows while the page is at rest, so we switch to it only after the page has scrolled.
/// Before iOS 26 the navigation bar already turns solid on scroll, so nothing changes there.
struct DSSolidTopScrollEdge: ViewModifier {
    @State private var isScrolled = false

    func body(content: Content) -> some View {
        #if os(visionOS)
        // visionOS has no scroll edge effects; windows draw their own glass
        content
        #else
        if #available(iOS 26.0, macOS 26.0, *) {
            content
                .onScrollGeometryChange(for: Bool.self) { geometry in
                    // True once the content has moved up from its resting spot
                    geometry.contentOffset.y + geometry.contentInsets.top > 1
                } action: { _, scrolled in
                    isScrolled = scrolled
                }
                .scrollEdgeEffectStyle(isScrolled ? .hard : .soft, for: .top)
        } else {
            content
        }
        #endif
    }
}

// MARK: - Section header

/// Every section on a page starts with this: a small tracked label, an optional
/// icon, and optional trailing content (a count, a "See all" link).
struct DSSectionHeader<Trailing: View>: View {
    let title: LocalizedStringKey
    var systemImage: String? = nil
    var isHighContrast = false
    @ViewBuilder var trailing: () -> Trailing
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        // At accessibility text sizes the count goes under the title: side by side, one of them was cut off
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: DS.Space.xs) {
                titleRow
                trailing()
            }
            .font(DS.Typography.label)
            .textCase(.uppercase)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
        } else {
            HStack(alignment: .firstTextBaseline, spacing: DS.Space.s) {
                titleRow
                Spacer(minLength: DS.Space.s)
                trailing()
            }
            .font(DS.Typography.label)
            .textCase(.uppercase)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
        }
    }

    private var titleRow: some View {
        HStack(alignment: .firstTextBaseline, spacing: DS.Space.s) {
            if let systemImage {
                Image(systemName: systemImage)
                    .foregroundStyle(isHighContrast ? Color.primary : DS.Palette.accent)
                    // Decorative: the title says it; otherwise VoiceOver reads the symbol's name first
                    .accessibilityHidden(true)
            }
            Text(title)
                .tracking(1.2)
                .foregroundStyle(isHighContrast ? Color.primary : Color.secondary)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        }
    }
}

extension DSSectionHeader where Trailing == EmptyView {
    init(_ title: LocalizedStringKey, systemImage: String? = nil, isHighContrast: Bool = false) {
        self.title = title
        self.systemImage = systemImage
        self.isHighContrast = isHighContrast
        self.trailing = { EmptyView() }
    }
}

// MARK: - Stat chip

/// A small capsule for facts and states: "Built 1856", "Big Ten", "Collegiate Gothic".
struct DSChip: View {
    let text: String
    var systemImage: String? = nil
    var tint: Color = .secondary
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        HStack(spacing: DS.Space.xs) {
            if let systemImage { Image(systemName: systemImage).accessibilityHidden(true) }
            // One line normally; wraps at accessibility sizes instead of cutting off ("Italian Renai…")
            Text(text)
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(.caption.weight(.semibold))
        .padding(.horizontal, DS.Space.m)
        .padding(.vertical, 6)
        .foregroundStyle(tint)
        .background(Capsule().fill(tint.opacity(DS.Opacity.o12)))
    }
}

// MARK: - Buttons

/// The one filled button a screen gets: Stamp, Start Quiz, Save for Offline.
struct DSPrimaryButtonStyle: ButtonStyle {
    var tint: Color = DS.Palette.accent
    var isHighContrast = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .lineLimit(2)
            .minimumScaleFactor(0.8)
            .multilineTextAlignment(.center)
            .padding(.vertical, DS.Space.l)
            .padding(.horizontal, DS.Space.m)
            .frame(maxWidth: .infinity, minHeight: DS.Size.tapTarget)
            .foregroundStyle(isHighContrast ? Color.primary : Color.white)
            .background(
                RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                    .fill(isHighContrast ? Color.clear : tint)
            )
            .overlay(
                RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                    .stroke(isHighContrast ? Color.primary : Color.clear, lineWidth: 2)
            )
            .opacity(configuration.isPressed ? DS.Opacity.o80 : 1)
    }
}

/// The press feedback for a whole card that is a button (the home progress card, the city page
/// tiles): a slight fade and shrink, with only the fade when Reduce Motion is on.
/// The card keeps its own look; this only adds the press.
struct DSCardPressStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? DS.Opacity.o80 : 1)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.98 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// A compact action in a row of two to four under the primary button: icon over a short label
/// on the card surface. Only the icon carries the tint, so a row of them reads as one group.
struct DSActionTileStyle: ButtonStyle {
    var tint: Color = DS.Palette.accent
    var isHighContrast = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .labelStyle(DSTileLabelStyle(tint: isHighContrast ? .primary : tint))
            .frame(maxWidth: .infinity, minHeight: 64)
            .padding(.vertical, DS.Space.m)
            .padding(.horizontal, DS.Space.xs)
            .background(
                RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                    .fill(isHighContrast ? Color.clear : DS.Palette.cardBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                    .stroke(isHighContrast ? Color.primary : Color.clear, lineWidth: 2)
            )
            .contentShape(RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous))
            .opacity(configuration.isPressed ? DS.Opacity.o70 : 1)
    }
}

private struct DSTileLabelStyle: LabelStyle {
    let tint: Color
    func makeBody(configuration: Configuration) -> some View {
        VStack(spacing: DS.Space.xs) {
            configuration.icon
                .font(.title3)
                .foregroundStyle(tint)
                .accessibilityHidden(true)
            configuration.title
                .font(.caption.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .multilineTextAlignment(.center)
        }
    }
}

/// A small tinted capsule for in-line extras next to content: Listen, Ask, Step into the Past.
struct DSPillButtonStyle: ButtonStyle {
    var tint: Color = DS.Palette.accent
    var isHighContrast = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(isHighContrast ? Color.primary : tint)
            .padding(.horizontal, DS.Space.m)
            .padding(.vertical, DS.Space.s)
            .frame(minHeight: 36)
            .background(Capsule().fill(isHighContrast ? Color.clear : tint.opacity(DS.Opacity.o12)))
            .overlay(Capsule().stroke(isHighContrast ? Color.primary : Color.clear, lineWidth: 2))
            .contentShape(Capsule())
            .opacity(configuration.isPressed ? DS.Opacity.o70 : 1)
    }
}

// MARK: - Link row

/// One row of a links card: tours, restaurants, hotels, the address. Every outbound link in
/// the app uses this, stacked inside a `dsCard(padding: 0)` with `DSRowDivider`s between rows.
struct DSLinkRow: View {
    let title: Text
    var subtitle: Text? = nil
    let systemImage: String
    /// arrow.up.right for another app or site, chevron.right for a page in Stamped
    var trailingSymbol = "arrow.up.right"
    var isHighContrast = false

    var body: some View {
        HStack(spacing: DS.Space.m) {
            Image(systemName: systemImage)
                .font(.body.weight(.semibold))
                .foregroundStyle(isHighContrast ? Color.primary : DS.Palette.accent)
                .frame(minWidth: 28)  // grows with the icon at large text sizes, so it never overlaps the title
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                title
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                if let subtitle {
                    subtitle
                        .font(.caption)
                        .foregroundStyle(isHighContrast ? Color.primary : Color.secondary)
                }
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: DS.Space.s)
            Image(systemName: trailingSymbol)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(isHighContrast ? Color.primary : Color.secondary)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, DS.Space.l)
        .padding(.vertical, DS.Space.m)
        .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
        .contentShape(Rectangle())
    }
}

/// Every outbound link (tours, tables, hotels, rentals) as one look: a single-row card with the
/// icon in brand orange and an arrow showing it leaves the page. Put it on the link's Label, or
/// on a container to style the Labels of link buttons inside it.
struct DSLinkLabelStyle: LabelStyle {
    var isHighContrast = false

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: DS.Space.m) {
            configuration.icon
                .font(.body.weight(.semibold))
                .foregroundStyle(isHighContrast ? Color.primary : DS.Palette.accent)
                .frame(minWidth: 28)  // grows with the icon at large text sizes, so it never overlaps the title
                .accessibilityHidden(true)
            configuration.title
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .multilineTextAlignment(.leading)
            Spacer(minLength: DS.Space.s)
            Image(systemName: "arrow.up.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(isHighContrast ? Color.primary : Color.secondary)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, DS.Space.l)
        .padding(.vertical, DS.Space.m)
        .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                .fill(isHighContrast ? Color.clear : DS.Palette.cardBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                .stroke(isHighContrast ? Color.primary : Color.clear, lineWidth: 2)
        )
        .contentShape(RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous))
    }
}

/// The hairline between rows in a links card, inset to line up with the row titles.
struct DSRowDivider: View {
    var body: some View {
        Divider().padding(.leading, DS.Space.l + 28 + DS.Space.m)
    }
}

// MARK: - Placeholder

/// What shows where a photo hasn't loaded or doesn't exist: the brand tint and one symbol.
/// Used for landmark thumbnails, rail cards and hero images so missing pictures look alike.
struct DSPlaceholder: View {
    var systemImage = "building.columns"
    var isHighContrast = false
    var cornerRadius: CGFloat = DS.Radius.small

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(isHighContrast ? Color.primary.opacity(DS.Opacity.o8) : DS.Palette.accent.opacity(DS.Opacity.o12))
            .overlay {
                Image(systemName: systemImage)
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(isHighContrast ? Color.primary : DS.Palette.accent.opacity(DS.Opacity.o80))
            }
            .accessibilityHidden(true)
    }
}

// MARK: - Loading row

/// The one "still fetching" line: a small spinner and a short caption, e.g. "Finding nearby spots…".
struct DSLoadingRow: View {
    let text: LocalizedStringKey

    var body: some View {
        HStack(spacing: DS.Space.s) {
            ProgressView().controlSize(.small)
            Text(text)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Rail card

/// A card in a sideways-scrolling row (Local Flavors, Stays Near Here): fixed width that grows
/// with text size, the card surface, content pinned to the top.
struct DSRailCard: ViewModifier {
    let width: CGFloat
    var isHighContrast = false

    func body(content: Content) -> some View {
        content
            .padding(DS.Space.m)
            .frame(width: width, alignment: .leading)
            .frame(minHeight: width, alignment: .top)
            .background(
                RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                    .fill(isHighContrast ? Color.clear : DS.Palette.cardBackground)
            )
            .overlay(
                RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous)
                    .stroke(Color.primary, lineWidth: isHighContrast ? 2 : 0)
            )
            .contentShape(RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous))
    }
}

extension View {
    func dsRailCard(width: CGFloat, isHighContrast: Bool = false) -> some View {
        modifier(DSRailCard(width: width, isHighContrast: isHighContrast))
    }

    /// The standard title for a screen shown in a sheet: inline, so every sheet's header lines up
    /// with its Done button. Top-level pages pushed in a stack keep their own large titles.
    func dsSheetTitle(_ title: LocalizedStringKey) -> some View {
        #if os(iOS)
        navigationTitle(title).navigationBarTitleDisplayMode(.inline)
        #else
        navigationTitle(title)
        #endif
    }
}

// MARK: - Shimmer Effect

extension View {
    func shimmering() -> some View { self.modifier(ShimmerModifier()) }
}

struct ShimmerModifier: ViewModifier {
    @State private var phase: CGFloat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            // Closure form: LinearGradient is both a View and a ShapeStyle, and
            // both have .blendMode, so .overlay(...) can't tell which is meant.
            // The @ViewBuilder closure only accepts Views, which settles it.
            .overlay {
                LinearGradient(
                    gradient: Gradient(colors: [.clear, .white.opacity(DS.Opacity.o40), .clear]),
                    startPoint: .init(x: phase - 0.3, y: 0),
                    endPoint: .init(x: phase, y: 0)
                )
                .blendMode(.screen)
            }
            .onAppear {
                // With Reduce Motion the placeholder stays still instead of sweeping forever
                guard !reduceMotion else { return }
                withAnimation(.linear(duration: 1.4).repeatForever(autoreverses: false)) { phase = 1.3 }
            }
    }
}

// MARK: - Symbol font

/// A system font at a `DS.SymbolSize`, scaled with Dynamic Type relative to a text style.
/// `scales: false` keeps it fixed, for glyphs inside a fixed-size shape (a map cluster bubble).
private struct DSSymbolFont: ViewModifier {
    @ScaledMetric private var size: CGFloat
    private let base: CGFloat
    private let weight: Font.Weight
    private let design: Font.Design
    private let scales: Bool

    init(size: CGFloat, weight: Font.Weight, design: Font.Design, relativeTo: Font.TextStyle, scales: Bool) {
        _size = ScaledMetric(wrappedValue: size, relativeTo: relativeTo)
        base = size
        self.weight = weight
        self.design = design
        self.scales = scales
    }

    func body(content: Content) -> some View {
        content.font(.system(size: scales ? size : base, weight: weight, design: design))
    }
}

extension View {
    /// e.g. `.dsSymbolFont(DS.SymbolSize.jumbo)` for a big empty-state icon
    func dsSymbolFont(_ size: CGFloat, weight: Font.Weight = .regular, design: Font.Design = .default,
                      relativeTo: Font.TextStyle = .body, scales: Bool = true) -> some View {
        modifier(DSSymbolFont(size: size, weight: weight, design: design, relativeTo: relativeTo, scales: scales))
    }
}
