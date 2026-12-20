//
//  VisionQuizView.swift
//  Tally-AVP
//
//  Ten-question architecture quiz for one city, using the same question types
//  as the iPhone quiz (QuestionType is shared between the two apps).
//

import SwiftUI

struct VisionQuizView: View {
    let cityName: String
    let buildings: [Building]

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var quiz: QuizRound

    init(cityName: String, buildings: [Building]) {
        self.cityName = cityName
        self.buildings = buildings
        _quiz = State(initialValue: QuizRound(buildings: buildings))
    }

    var body: some View {
        NavigationStack {
            Group {
                if quiz.isFinished {
                    results
                } else if let building = quiz.building {
                    question(for: building)
                } else {
                    ContentUnavailableView("Not enough landmarks for a quiz", systemImage: "questionmark.circle")
                }
            }
            .padding(DS.Space.hero)
            .navigationTitle("\(cityName) Quiz")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .frame(minWidth: DS.Size.s700, minHeight: DS.Size.s600)
    }

    // MARK: - Question

    private func question(for building: Building) -> some View {
        VStack(alignment: .leading, spacing: DS.Space.xl) {
            HStack {
                Text("Question \(quiz.questionNumber) of \(QuizRound.length)")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                Spacer()
                Label("\(quiz.score)", systemImage: "star.fill")
                    .font(.headline)
                    .foregroundStyle(DS.Palette.accent)
                    // The star alone doesn't say it's the score
                    .accessibilityLabel(Text("Score: \(quiz.score)"))
            }
            ProgressView(value: Double(quiz.questionNumber - 1), total: Double(QuizRound.length))
                .tint(DS.Palette.accent)
                .accessibilityHidden(true)   // "Question 3 of 10" above says the same

            // A clue card about the building (hides whatever is being asked)
            VStack(alignment: .leading, spacing: DS.Space.s) {
                if quiz.type != .name { Text(building.name).font(DS.Typography.display(.title2)) }
                Text(building.description)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    // At the largest text sizes four lines cut the clue short
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 4)
            }
            .padding(DS.Space.xl)
            .frame(maxWidth: .infinity, alignment: .leading)
            .glassBackgroundEffect(in: RoundedRectangle(cornerRadius: DS.Radius.large))

            // `prompt` is a plain String from the shared QuestionType, so wrap it in
            // LocalizedStringKey to look it up in Localizable.xcstrings.
            Text(LocalizedStringKey(quiz.type.prompt))
                .font(.title.bold())
                .accessibilityAddTraits(.isHeader)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: DS.Space.l) {
                ForEach(quiz.options, id: \.self) { option in
                    Button {
                        quiz.answer(option)
                        // Short pause so the green/red colours can be seen, then move on
                        Task {
                            try? await Task.sleep(for: .seconds(1.2))
                            withAnimation(DS.Motion.standard) { quiz.nextQuestion() }
                        }
                    } label: {
                        Text(option)
                            .font(.title3.weight(.semibold))
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity, minHeight: DS.Size.s70)
                    }
                    .tint(tint(for: option))
                    .disabled(quiz.selected != nil)
                    // Green and red say right or wrong; VoiceOver says it in words
                    .accessibilityValue(answerResult(for: option))
                }
            }
        }
    }

    /// After answering: the right answer turns green, a wrong pick turns red.
    private func tint(for option: String) -> Color? {
        guard let selected = quiz.selected else { return nil }
        if option == quiz.correctAnswer { return .green }
        if option == selected { return .red }
        return nil
    }

    /// "Correct" for the right answer and "Wrong" for a wrong pick, once answered
    private func answerResult(for option: String) -> Text {
        guard let selected = quiz.selected else { return Text(verbatim: "") }
        if option == quiz.correctAnswer { return Text("Correct") }
        if option == selected { return Text("Wrong") }
        return Text(verbatim: "")
    }

    // MARK: - Results

    private var results: some View {
        VStack(spacing: DS.Space.gutter) {
            Image(systemName: quiz.score >= 8 ? "rosette" : "checkmark.seal")
                .dsSymbolFont(DS.SymbolSize.display)
                .foregroundStyle(DS.Palette.accent)
                .accessibilityHidden(true)   // decoration; the score is read below
            Text("\(quiz.score) out of \(QuizRound.length)")
                .font(.extraLargeTitle)
            Text(resultMessage)
                .font(.title2)
                .foregroundStyle(.secondary)
            Button("Play Again") { quiz = QuizRound(buildings: buildings) }
                .buttonStyle(.borderedProminent)
                .tint(DS.Palette.accent)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// Typed as LocalizedStringKey so these get translated. (A `? "a" : "b"`
    /// of plain literals would be a String, which Text shows untranslated.)
    private var resultMessage: LocalizedStringKey {
        if quiz.score == QuizRound.length { return "Perfect score!" }
        if quiz.score >= 6 { return "Well done!" }
        return "Keep exploring and try again."
    }
}

// MARK: - Quiz state

/// One round of 10 questions. A plain struct held in @State, like a small model in SwiftUI.
struct QuizRound {
    static let length = 10

    private let buildings: [Building]
    private var queue: [Building]
    private(set) var building: Building?
    private(set) var type: QuestionType = .name
    private(set) var options: [String] = []
    private(set) var selected: String?
    private(set) var score = 0
    private(set) var questionNumber = 0

    var isFinished: Bool { questionNumber > Self.length }

    init(buildings: [Building]) {
        self.buildings = buildings
        self.queue = buildings.shuffled()
        nextQuestion()
    }

    var correctAnswer: String {
        guard let building else { return "" }
        return Self.answer(type, for: building)
    }

    mutating func answer(_ option: String) {
        guard selected == nil else { return }
        selected = option
        if option == correctAnswer { score += 1 }
    }

    mutating func nextQuestion() {
        selected = nil
        questionNumber += 1
        guard questionNumber <= Self.length, buildings.count >= 4 else { building = nil; return }
        if queue.isEmpty { queue = buildings.shuffled() }
        let next = queue.removeFirst()
        building = next
        type = Self.types(for: next).randomElement() ?? .name

        let correct = Self.answer(type, for: next)
        let others = Set(buildings.map { Self.answer(type, for: $0) }).subtracting([correct, ""])
        options = (Array(others.shuffled().prefix(3)) + [correct]).shuffled()
    }

    /// Only ask about things this building actually has data for (same rule as iPhone).
    private static func types(for building: Building) -> [QuestionType] {
        var types: [QuestionType] = [.name]
        if building.knownStyle != nil { types.append(.style) }
        if building.hasKnownYear { types.append(.year) }
        let architect = building.architect.trimmingCharacters(in: .whitespaces)
        if !architect.isEmpty && architect.lowercased() != "unknown" { types.append(.architect) }
        if building.numberOfStories > 0 { types.append(.stories) }
        return types
    }

    private static func answer(_ type: QuestionType, for building: Building) -> String {
        switch type {
        case .name: building.name
        // "" for unrecorded values, so they never show up as wrong choices either
        case .style: building.knownStyle == nil ? "" : building.localizedStyle  // in the user's language
        case .year: building.hasKnownYear ? String(building.yearBuilt) : ""
        case .architect: building.architect
        case .stories: String(localized: "\(building.numberOfStories) floors")
        }
    }
}
