//
//  SwiftUIView.swift
//  Stamped!
//
//  Created by George Clinkscales on 1/27/26.
//

import SwiftUI

struct QuizView: View {
    @StateObject private var viewModel: QuizViewModel
    @Environment(\.dismiss) var dismiss
    
    @Environment(\.horizontalSizeClass) var horizontalSizeClass
    @Environment(\.colorSchemeContrast) private var systemContrast
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    
    @AppStorage("high_contrast_mode") var manualHighContrast = false
    @AppStorage("reduce_motion") var manualReduceMotion = false
    
    private var isHighContrast: Bool { manualHighContrast || systemContrast == .increased }
    private var reduceMotion: Bool { manualReduceMotion || systemReduceMotion }
    private var brandColor: Color { isHighContrast ? .primary : Color.adventureOrange }
    @Environment(\.hasRoomForWideLayout) private var hasRoomForWideLayout

    @ScaledMetric(relativeTo: .subheadline) private var factIconSize: CGFloat = 20
    @ScaledMetric(relativeTo: .headline) private var missIconSize: CGFloat = 16
    /// The tiny "FIELD DATA" / "STYLE" tags were a fixed 10pt; now they grow with Dynamic Type
    @ScaledMetric(relativeTo: .caption2) private var tagLabelSize: CGFloat = 10
    @ScaledMetric(relativeTo: .largeTitle) private var resultScoreSize: CGFloat = 72

    init(buildings: [Building], cityName: String) {
        _viewModel = StateObject(wrappedValue: QuizViewModel(buildings: buildings, cityName: cityName))
    }

    var body: some View {
        GeometryReader { proxy in
            let isPortrait = proxy.size.height > proxy.size.width
            let useSideBySide = hasRoomForWideLayout && horizontalSizeClass == .regular && !isPortrait
            
            NavigationStack {
                ZStack {
                    backgroundLayer
                    
                    VStack(spacing: DS.Space.none) {
                        if viewModel.isGameOver {
                            resultsView
                                .transition(reduceMotion ? .opacity : .asymmetric(insertion: .scale, removal: .opacity))
                        } else if let building = viewModel.currentBuilding {
                            // Pass the live orientation state down
                            adaptiveLayout(building, useSideBySide: useSideBySide, isPortrait: isPortrait)
                        }
                    }
                    
                    if viewModel.showingStreakCelebration {
                        streakCelebrationOverlay.zIndex(1)
                    }
                }
                .navigationTitle("\(viewModel.cityName) Expert")
                .navigationBarTitleDisplayMode(.inline)
                #if !os(macOS)
                // On the Mac the quiz is its own window, closed with the window's close button
                .toolbar {
                    // Trailing, like the other modals' Done buttons
                    AppToolbarItem(placement: .confirmationAction) {
                        Button("Exit") { dismiss() }
                            .closesWithCommandW()
                            .fontWeight(isHighContrast ? .black : .bold)
                            .foregroundColor(brandColor)
                    }
                }
                #endif
            }
        }
    }
}

// MARK: - Layout Orchestration
private extension QuizView {
    
    @ViewBuilder
    func adaptiveLayout(_ building: Building, useSideBySide: Bool, isPortrait: Bool) -> some View {
        if useSideBySide {
            ipadLandscapeLayout(building)
        } else {
            stackedLayout(building, isPortrait: isPortrait)
        }
    }

    func stackedLayout(_ building: Building, isPortrait: Bool) -> some View {
        ScrollViewReader { scroller in
            ScrollView {
                VStack(spacing: DS.Space.section) {
                    headerView(useSideBySide: false)
                        .id(ScrollTarget.top)

                    ProgressView(value: Double(viewModel.questionCount), total: Double(viewModel.maxQuestions))
                        .tint(brandColor)
                        .scaleEffect(x: 1, y: 1.5)
                        .accessibilityValue(Text("\(viewModel.questionCount) of \(viewModel.maxQuestions)"))
                        .padding(.horizontal, DS.Space.gutter)

                    dossierCard(building)
                        .padding(.horizontal, DS.Space.gutter)
                
                    voiceControlSection(useSideBySide: false)
                        .padding(.horizontal, DS.Space.gutter)
                
                    interactionArea(useSideBySide: false, isPortrait: isPortrait)


                    Spacer(minLength: 40)
                }
                .padding(.top)
                // One shared width for the card, voice button and answers, centered.
                // An iPhone is narrower than this, so it only kicks in on iPad.
                .frame(maxWidth: Self.stackedMaxWidth)
                .frame(maxWidth: .infinity)
            }
            // After an answer the facts line and Next button can sit below the fold on
            // iPhone, so bring them up; a new question starts back at the top.
            .onChange(of: viewModel.selectedOption) { _, selected in
                guard selected != nil else { return }
                DispatchQueue.main.async {
                    withAnimation(reduceMotion ? nil : DS.Motion.ease) {
                        scroller.scrollTo(ScrollTarget.next, anchor: .bottom)
                    }
                }
            }
            .onChange(of: viewModel.questionCount) { _, _ in
                scroller.scrollTo(ScrollTarget.top, anchor: .top)
            }
        }
    }

    /// The widest the stacked (portrait) quiz gets, so nothing stretches across an iPad
    static let stackedMaxWidth: CGFloat = 720

    /// Spots the stacked layout scrolls to
    enum ScrollTarget: Hashable {
        case top, next
    }
    
    func ipadLandscapeLayout(_ building: Building) -> some View {
        HStack(spacing: DS.Space.none) {
            VStack(spacing: DS.Space.xlPlus) {
                headerView(useSideBySide: true)
                
                ProgressView(value: Double(viewModel.questionCount), total: Double(viewModel.maxQuestions))
                    .tint(brandColor)
                    .scaleEffect(x: 1, y: 2)
                    .accessibilityValue(Text("\(viewModel.questionCount) of \(viewModel.maxQuestions)"))
                
                dossierCard(building)
                
                Spacer()
                
                voiceControlSection(useSideBySide: true)
            }
            .padding(DS.Space.hero)
            .frame(width: DS.Size.s450)
            
            ZStack {
                Color.primary.opacity(isHighContrast ? 0 : DS.Opacity.o3)
                    .ignoresSafeArea()
                
                interactionArea(useSideBySide: true, isPortrait: false)
                    .padding(DS.Space.rowIndent)
            }
        }
    }
    
    func interactionArea(useSideBySide: Bool, isPortrait: Bool) -> some View {
        VStack(spacing: DS.Space.section) {
            if useSideBySide { Spacer() }
            
            VStack(spacing: DS.Space.m) {
                Text("FIELD INQUIRY")
                    .font(.caption2.bold())
                    .foregroundColor(brandColor)
                    .tracking(2)
                
                Text(viewModel.promptText)
                    .font(.system(hasRoomForWideLayout ? .title : .headline, design: .serif))
                    .fontWeight(isHighContrast ? .black : .bold)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal)

            answerButtonSection(useSideBySide: useSideBySide, isPortrait: isPortrait)

            if viewModel.selectedOption != nil {
                answerFollowUp
                    .padding(.horizontal, DS.Space.gutter)
                    .transition(.opacity)
            }

            hintSection
            
            if useSideBySide { Spacer() }
        }
    }
}

// MARK: - Components
private extension QuizView {
    
    var backgroundLayer: some View {
        (isHighContrast ? Color(UIColor.systemBackground) : Color(UIColor.systemGroupedBackground))
            .ignoresSafeArea()
    }

    func headerView(useSideBySide: Bool) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: DS.Space.xs) {
                Text("LOG \(viewModel.questionCount) OF \(viewModel.maxQuestions)")
                    .font(.system(.caption, design: .monospaced).bold())
                    .foregroundColor(.secondary)
                Text("SCORE: \(viewModel.score)")
                    .font(.title3.bold())
                    .foregroundColor(brandColor)
            }
            .accessibilityElement(children: .combine)
            Spacer()
            if viewModel.currentStreak > 1 {
                streakBadge
            }
        }
        .padding(.horizontal, DS.Space.gutter)
    }

    var streakBadge: some View {
        HStack(spacing: DS.Space.xsPlus) {
            Image(systemName: "flame.fill")
                .accessibilityHidden(true)
            Text("\(viewModel.currentStreak)")
        }
        // A bare number with a flame means nothing when read aloud
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("\(viewModel.currentStreak) correct in a row"))
        .font(.headline.bold()).foregroundColor(.white)
        .padding(.horizontal, DS.Space.l).padding(.vertical, DS.Space.s)
        .background(
            LinearGradient(colors: [brandColor, .orange], startPoint: .topLeading, endPoint: .bottomTrailing)
        )
        .clipShape(Capsule())
    }

    @ViewBuilder
    func answerButtonSection(useSideBySide: Bool, isPortrait: Bool) -> some View {
        Group {
            if hasRoomForWideLayout && !isPortrait {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: DS.Space.gutter), GridItem(.flexible(), spacing: DS.Space.gutter)], spacing: DS.Space.l) {
                    buttonsContent
                }
            } else {
                VStack(spacing: DS.Space.l) {
                    buttonsContent
                }
            }
        }
        .modifier(ShakeEffect(animatableData: viewModel.shakeTrigger))
        .padding(.horizontal, DS.Space.gutter)
    }

    @ViewBuilder
    var buttonsContent: some View {
        ForEach(viewModel.options, id: \.self) { option in
            Button {
                withAnimation(reduceMotion ? nil : DS.Motion.Spring.r30) {
                    viewModel.processAnswer(option, reduceMotion: reduceMotion)
                }
            } label: {
                HStack(spacing: DS.Space.m) {
                    Text(option)
                        .font(.system(hasRoomForWideLayout ? .title3 : .body, design: .rounded))
                        .fontWeight(isHighContrast ? .black : .bold)
                        .multilineTextAlignment(.leading)
                        // At accessibility sizes the answer wraps instead of being cut off
                        .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
                        .minimumScaleFactor(0.85)
                    
                    Spacer()
                    
                    selectionIcon(for: option)
                }
                .padding(.horizontal, DS.Space.xl)
                .padding(.vertical, DS.Space.lPlus)
                .frame(maxWidth: .infinity)
                // Fixed height normally; grows with the text at accessibility sizes
                .frame(height: dynamicTypeSize.isAccessibilitySize ? nil : (hasRoomForWideLayout ? DS.Size.s80 : DS.Size.s70))
                .background(
                    RoundedRectangle(cornerRadius: DS.Radius.card)
                        .fill(buttonBackgroundColor(for: option))
                )
                .foregroundColor(buttonForegroundColor(for: option))
                .overlay(
                    RoundedRectangle(cornerRadius: DS.Radius.card)
                        .stroke(isHighContrast ? Color.primary : Color.primary.opacity(DS.Opacity.o10), lineWidth: 1)
                )
            }
            .disabled(viewModel.selectedOption != nil || viewModel.showingStreakCelebration)
            // The green/red colors and check/cross icons, in words
            .accessibilityValue(answerAccessibilityValue(for: option))
            .accessibilityAddTraits(viewModel.selectedOption == option ? .isSelected : [])
        }
    }

    /// After answering: "Correct answer" on the right option, "Incorrect" on a wrong pick
    func answerAccessibilityValue(for option: String) -> Text {
        guard let selected = viewModel.selectedOption else { return Text(verbatim: "") }
        if option == viewModel.getCorrectAnswer() { return Text("Correct answer") }
        if option == selected { return Text("Incorrect") }
        return Text(verbatim: "")
    }

    func selectionIcon(for option: String) -> some View {
        Group {
            if let selected = viewModel.selectedOption {
                if option == viewModel.getCorrectAnswer() {
                    Image(systemName: "checkmark.circle.fill")
                } else if selected == option {
                    Image(systemName: "xmark.circle.fill")
                } else {
                    Image(systemName: "circle")
                }
            } else {
                Image(systemName: "circle")
            }
        }
        .font(.title3)
        .accessibilityHidden(true) // read as the button's value instead
    }

    func buttonBackgroundColor(for option: String) -> Color {
        if let selected = viewModel.selectedOption {
            if option == viewModel.getCorrectAnswer() { return .green }
            if selected == option { return .red }
            
            return isHighContrast ? Color(UIColor.systemBackground) : DS.Palette.cardBackground.opacity(DS.Opacity.o50)
        }
        
        return isHighContrast ? Color(UIColor.systemBackground) : DS.Palette.cardBackground
    }
    
    func buttonForegroundColor(for option: String) -> Color {
        if let selected = viewModel.selectedOption {
            if option == viewModel.getCorrectAnswer() || selected == option {
                return .white
            }
        }
        return .primary
    }

    func dossierCard(_ building: Building) -> some View {
        VStack(alignment: .leading, spacing: DS.Space.lPlus) {
                HStack {
                    Label("FIELD DATA", systemImage: "antenna.radiowaves.left.and.right")
                        .font(.system(size: tagLabelSize, weight: .black))
                        .foregroundColor(brandColor)
                    Spacer()
                    Circle()
                        .fill(Color.green)
                        .frame(width: DS.Size.s8, height: DS.Size.s8)
                        .opacity(viewModel.selectedOption == nil ? 1.0 : DS.Opacity.o30)
                        .accessibilityHidden(true) // decorative status light
                }
                
                Text(viewModel.currentQuestionType == .name ? "IDENTIFICATION REQUIRED" : building.name.uppercased())
                    .font(.system(hasRoomForWideLayout ? .title2 : .headline, design: .serif).bold())
                    .foregroundColor(viewModel.currentQuestionType == .name ? .secondary : .primary)
                    .italic(viewModel.currentQuestionType == .name)
                
                Divider().background(brandColor.opacity(DS.Opacity.o30))

                if viewModel.isPhotoQuestion {
                    // The photo replaces the data rows; no caption, and VoiceOver
                    // doesn't read the name. If it can't load, the view model
                    // swaps in a different question about this building.
                    WikiBuildingPhoto(
                        building: building,
                        height: hasRoomForWideLayout ? 280 : 200,
                        accessibilityLabelText: String(localized: "Photo of the building in question"),
                        onUnavailable: { viewModel.photoUnavailable(for: building.id) }
                    )
                    // A fresh photo view per building, so the last one's photo never lingers
                    .id(building.id)
                    .clipShape(RoundedRectangle(cornerRadius: DS.Radius.card, style: .continuous))
                } else {
                    VStack(alignment: .leading, spacing: DS.Space.mPlus) {
                        if let style = building.knownStyle {
                            dossierRow(label: "STYLE", value: style, icon: "fossil.shell", hide: viewModel.currentQuestionType == .style)
                        }
                        if building.hasKnownYear {
                            dossierRow(label: "YEAR", value: "\(building.yearBuilt)", icon: "calendar", hide: viewModel.currentQuestionType == .year)
                        }
                        // 0 means the story count isn't known (common for campus buildings)
                        if building.numberOfStories > 0 {
                            dossierRow(label: "STORIES", value: String(localized: "\(building.numberOfStories) Stories"), icon: "building.2", hide: viewModel.currentQuestionType == .stories)
                        }
                        if let architect = building.knownArchitect {
                            dossierRow(label: "ARCHITECT", value: architect, icon: "person.text.rectangle", hide: viewModel.currentQuestionType == .architect)
                        }
                    }
                }
            }
        .padding(hasRoomForWideLayout ? DS.Space.section : DS.Space.xl)
        .background(
            RoundedRectangle(cornerRadius: DS.Radius.large, style: .continuous)
                .fill(isHighContrast ? Color(UIColor.systemBackground) : DS.Palette.cardBackground)
        )
    }

    func dossierRow(label: LocalizedStringKey, value: String, icon: String, hide: Bool) -> some View {
        HStack(spacing: DS.Space.m) {
            Image(systemName: icon)
                .font(.footnote)
                .frame(width: DS.Size.s24, height: DS.Size.s24)
                .background(brandColor.opacity(DS.Opacity.o15))
                .foregroundColor(brandColor)
                .clipShape(Circle())
                .accessibilityHidden(true)
            
            VStack(alignment: .leading, spacing: DS.Space.xxs) {
                Text(label).font(.system(size: tagLabelSize, weight: .black)).foregroundColor(.secondary)
                Text(hide ? "CLASSIFIED" : value)
                    .font(.system(hasRoomForWideLayout ? .headline : .subheadline, design: .rounded).bold())
                    .foregroundColor(hide ? brandColor.opacity(DS.Opacity.o60) : .primary)
            }
        }
        // "STYLE, Art Deco" as one element
        .accessibilityElement(children: .combine)
    }

    var resultsView: some View {
        ScrollView {
            VStack(spacing: DS.Space.section) {
                Spacer(minLength: 40)

                // Stars
                HStack(spacing: DS.Space.sPlus) {
                    ForEach(0..<3, id: \.self) { i in
                        let earned = i < viewModel.starCount
                        StarShape()
                            .fill(earned ? brandColor : Color.clear)
                            .overlay(
                                StarShape()
                                    .stroke(earned ? Color.clear : Color(UIColor.systemGray4), lineWidth: 2)
                            )
                            .frame(width: DS.Size.tapTarget, height: DS.Size.tapTarget)
                    }
                }
                // Three shapes VoiceOver can't describe; say the count instead
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("\(viewModel.starCount) of 3 stars"))

                // Score
                VStack(spacing: DS.Space.xsPlus) {
                    Text("\(viewModel.score)/\(viewModel.maxQuestions)")
                        .font(.system(size: resultScoreSize, weight: .black, design: .rounded))
                        .foregroundColor(brandColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        // "7 of 10", not "7 slash 10"
                        .accessibilityLabel(Text("\(viewModel.score) of \(viewModel.maxQuestions)"))
                        .accessibilityAddTraits(.isHeader)
                    Text(viewModel.resultMessage)
                        .font(.title3.bold())
                        .foregroundColor(.secondary)
                }

                // Personal best badge or stats
                if viewModel.brokeHighScore {
                    Label("New Personal Best!", systemImage: "trophy.fill")
                        .font(.headline.bold())
                        .foregroundColor(.white)
                        .padding(.horizontal, DS.Space.gutter)
                        .padding(.vertical, DS.Space.sPlus)
                        .background(brandColor)
                        .clipShape(Capsule())
                } else {
                    VStack(spacing: DS.Space.xs) {
                        Text("Best: \(viewModel.highScore)/\(viewModel.maxQuestions)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        if viewModel.bestStreak > 1 {
                            Text("Longest streak: \(viewModel.bestStreak)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }

                missesSection

                Button { dismiss() } label: {
                    Text("RETURN TO CITY")
                        .font(.headline)
                        .frame(maxWidth: DS.Size.s300)
                        .padding(.vertical, DS.Space.gutter)
                        .background(brandColor)
                        .foregroundColor(.white)
                        .clipShape(Capsule())
                }

                Spacer(minLength: 40)
            }
            .padding(.horizontal, DS.Space.gutter)
        }
    }

    // MARK: After the Answer

    /// The building's facts in one line, then the button to move on.
    var answerFollowUp: some View {
        VStack(spacing: DS.Space.l) {
            HStack(alignment: .top, spacing: DS.Space.m) {
                Image(systemName: "info.circle.fill")
                    .font(.system(size: factIconSize))
                    .foregroundStyle(brandColor)
                    .accessibilityHidden(true)
                Text(viewModel.factLine)
                    .font(.system(.subheadline, design: .rounded))
                    .fontWeight(isHighContrast ? .bold : .semibold)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .dsCard(isHighContrast: isHighContrast)

            Button { viewModel.nextQuestion(reduceMotion: reduceMotion) } label: {
                Label(viewModel.isLastQuestion ? "See Results" : "Next Question",
                      systemImage: viewModel.isLastQuestion ? "flag.checkered" : "arrow.right")
                    .font(.headline)
                    .frame(maxWidth: DS.Size.s300)
                    .padding(.vertical, DS.Space.l)
                    .background(brandColor)
                    .foregroundColor(isHighContrast ? Color(UIColor.systemBackground) : .white)
                    .clipShape(Capsule())
            }
            .disabled(viewModel.showingStreakCelebration)
            .keyboardShortcut(.defaultAction)
            .id(ScrollTarget.next)
        }
    }

    // MARK: Review Your Misses

    @ViewBuilder
    var missesSection: some View {
        if !viewModel.misses.isEmpty {
            VStack(alignment: .leading, spacing: DS.Space.m) {
                DSSectionHeader("Review your misses", systemImage: "arrow.uturn.backward.circle", isHighContrast: isHighContrast)
                ForEach(viewModel.misses) { miss in
                    missRow(miss)
                }
            }
            .frame(maxWidth: DS.Size.s600)
        }
    }

    func missRow(_ miss: QuizMiss) -> some View {
        HStack(alignment: .top, spacing: DS.Space.m) {
            Image(systemName: missIcon(for: miss))
                .font(.system(size: missIconSize))
                .frame(width: missIconSize * 1.75, height: missIconSize * 1.75)
                .background(brandColor.opacity(DS.Opacity.o15))
                .foregroundColor(brandColor)
                .clipShape(Circle())
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: DS.Space.xs) {
                Text(miss.buildingName)
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                // For "which landmark?" questions the building's name is the answer
                if miss.questionType != .name {
                    Text("Correct answer: \(miss.correctAnswer)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text("Your answer: \(miss.givenAnswer)")
                    .font(.subheadline)
                    .foregroundStyle(isHighContrast ? .primary : .secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .dsCard(isHighContrast: isHighContrast)
        .accessibilityElement(children: .combine)
    }

    /// The same icons the data card uses for each kind of fact
    func missIcon(for miss: QuizMiss) -> String {
        if miss.isPhoto { return "photo" }
        switch miss.questionType {
        case .name: return "building.columns"
        case .style: return "fossil.shell"
        case .year: return "calendar"
        case .architect: return "person.text.rectangle"
        case .stories: return "building.2"
        }
    }

    var hintSection: some View {
        VStack(spacing: DS.Space.l) {
            Button(action: { withAnimation(reduceMotion ? nil : DS.Motion.standard) { viewModel.showHint.toggle() } }) {
                Label(viewModel.showHint ? "Conceal Hint" : "Request Hint", systemImage: "lightbulb.fill")
                    .font(.caption.bold())
                    .padding(.horizontal, DS.Space.gutter).padding(.vertical, DS.Space.sPlus)
                    .background(Capsule().stroke(viewModel.showHint ? brandColor : Color.secondary.opacity(DS.Opacity.o30)))
            }
            .foregroundColor(viewModel.showHint ? brandColor : .secondary)
            
            if viewModel.showHint {
                Text(viewModel.getHintText())
                    .padding()
                    .background(RoundedRectangle(cornerRadius: DS.Radius.small).fill(brandColor.opacity(DS.Opacity.o15)))
                    .padding(.horizontal, DS.Space.gutter)
            }
        }
    }

    func voiceControlSection(useSideBySide: Bool) -> some View {
        VStack(spacing: DS.Space.s) {
            Button(action: {
                if viewModel.isListening { viewModel.stopVoiceInput() }
                else { viewModel.startVoiceInput(reduceMotion: reduceMotion) }
            }) {
                HStack {
                    Image(systemName: viewModel.isListening ? "waveform" : "mic.fill")
                        .font(.headline)
                        .accessibilityHidden(true)
                    
                    Text(viewModel.isListening ? "LISTENING..." : "ANSWER VIA VOICE")
                        .font(.system(.caption, design: .monospaced).bold())
                }
                .padding()
                .frame(maxWidth: .infinity)
                .background(viewModel.isListening ? Color.red.opacity(DS.Opacity.o10) : Color.clear)
                .foregroundColor(viewModel.isListening ? .red : brandColor)
                .overlay(
                    RoundedRectangle(cornerRadius: DS.Radius.small)
                        .stroke(viewModel.isListening ? Color.red : brandColor, lineWidth: 2)
                )
            }
            
            if viewModel.isListening {
                Text(viewModel.voicePromptText)
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .transition(.opacity)
            }
        }
        // The iPhone keeps a little extra inset; on iPad the button matches the card's width
        .padding(.horizontal, (useSideBySide || hasRoomForWideLayout) ? 0 : 20)
    }
    
    var streakCelebrationOverlay: some View {
        ZStack {
            Color.black.opacity(DS.Opacity.o92).ignoresSafeArea()
            VStack(spacing: DS.Space.xlPlus) {
                Image(systemName: "flame.fill").dsSymbolFont(DS.SymbolSize.giant)
                    .foregroundStyle(LinearGradient(colors: [.orange, .red], startPoint: .top, endPoint: .bottom))
                    .accessibilityHidden(true)
                Text("\(viewModel.streakMilestone) IN A ROW").font(.system(.largeTitle, weight: .black)).foregroundColor(.white)
                    .multilineTextAlignment(.center).padding(.horizontal, DS.Space.xl)
            }
        }
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                withAnimation(DS.Motion.standard) { viewModel.showingStreakCelebration = false }
            }
        }
    }
}
