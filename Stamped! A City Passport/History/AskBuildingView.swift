//
//  AskBuildingView.swift
//  Stamped! A City Passport
//
//  Ask the building: type or dictate a question and the landmark answers, in the
//  first person, using only the app's own facts about it (its description, dates,
//  architect, style and timeline). Apple's on-device model writes the answer, so
//  nothing leaves the device; it's told to say it doesn't know rather than guess.
//  The answer is read aloud.
//

import SwiftUI
import FoundationModels
import AVFoundation

/// Whether this device can offer Ask the building at all. Ask needs iOS 26 and a device
/// that can run Apple Intelligence; one that can, with it switched off, is told how to turn it on.
enum AskBuilding {
    static var canOffer: Bool {
        guard #available(iOS 26.0, macOS 26.0, visionOS 26.0, *) else { return false }
        if case .unavailable(.deviceNotEligible) = SystemLanguageModel.default.availability { return false }
        return true
    }
}

@available(iOS 26.0, macOS 26.0, visionOS 26.0, *)
struct AskBuildingView: View {
    let building: Building
    let cityName: String

    @Environment(\.dismiss) private var dismiss
    @State private var question = ""
    @State private var answers: [(question: String, answer: String)] = []
    @State private var isThinking = false
    @State private var session: LanguageModelSession?
    @State private var speaker = AVSpeechSynthesizer()
    /// Shared with Listen: one "Got it" hides the better-voice tip everywhere
    @AppStorage("listenVoiceTipDismissed") private var voiceTipDismissed = false
    @FocusState private var fieldFocused: Bool

    private var isAvailable: Bool {
        if case .available = SystemLanguageModel.default.availability { return true }
        return false
    }

    private let suggestions = [
        String(localized: "When were you built?"), String(localized: "Who designed you?"),
        String(localized: "What were you used for?"), String(localized: "What happened here?"),
    ]

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: DS.Space.l) {
                if !isAvailable {
                    ContentUnavailableView(
                        "Apple Intelligence Is Off",
                        systemImage: "apple.intelligence",
                        description: Text("Turn on Apple Intelligence in Settings to ask landmarks questions.")
                    )
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: DS.Space.l) {
                            ForEach(answers.indices, id: \.self) { index in
                                VStack(alignment: .leading, spacing: DS.Space.s) {
                                    Text(answers[index].question).font(.headline)
                                    Text(answers[index].answer).font(.body)
                                }
                            }
                            if isThinking {
                                // The answer's lines, as a skeleton, while it's written
                                DSLoadingRow(text: "Thinking…", layout: .text(3))
                                    .padding(.vertical, DS.Space.xs)
                            }
                            // Only the basic, robotic voice is installed: say where to get a better one
                            if !answers.isEmpty && !voiceTipDismissed && Locale.current.language.languageCode?.identifier == "en"
                                && AudioStoryPlayer.hasOnlyBasicVoice {
                                VoiceTip(tint: DS.Palette.accent) { voiceTipDismissed = true }
                            }
                            if answers.isEmpty && !isThinking {
                                // A few questions to start with
                                FlowRow(suggestions) { suggestion in
                                    Button(suggestion) { ask(suggestion) }
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    HStack {
                        // The keyboard's microphone dictates the question
                        TextField("Ask \(building.displayName) a question", text: $question)
                            .textFieldStyle(.roundedBorder)
                            .focused($fieldFocused)
                            .onSubmit { ask(question) }
                        Button("Ask") { ask(question) }
                            .disabled(question.trimmingCharacters(in: .whitespaces).isEmpty || isThinking)
                    }
                    Text("Answers come only from Stamped's facts about this landmark, written on your device.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(DS.Space.xl)
            .tint(DS.Palette.accent)
            .navigationTitle(Text("Ask \(building.displayName)"))
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                AppToolbarItem(placement: .cancellationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        #if !os(iOS)
        .frame(minWidth: DS.Size.s560, minHeight: DS.Size.s520)
        #endif
        .task(id: building.id) { await startSession() }
        .onDisappear { speaker.stopSpeaking(at: .immediate) }
    }

    // MARK: - Asking

    private func ask(_ text: String) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isThinking, let session else { return }
        question = ""
        isThinking = true
        Task {
            let answer: String
            do {
                if let direct = Self.directAnswer(to: text, building: building) {
                    answer = direct
                } else {
                    answer = try await session.respond(to: text).content
                }
            } catch {
                answer = String(localized: "Sorry, I couldn't answer that just now.")
                GlobalProgressManager.shared.noteProblem()
            }
            answers.append((text, answer))
            isThinking = false
            speak(answer)
        }
    }

    private func speak(_ text: String) {
        speaker.stopSpeaking(at: .immediate)
        #if os(iOS)
        // Heard even with the ringer switch off, like the landmark's story
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        #endif
        let utterance = AVSpeechUtterance(string: text)
        // The best installed voice (Premium or Enhanced when downloaded), not the basic robotic one
        utterance.voice = AudioStoryPlayer.bestVoice(forLanguage: Locale.current.language.languageCode?.identifier ?? "en")
        speaker.speak(utterance)
    }

    /// One conversation per landmark, primed with everything Stamped knows about it
    private func startSession() async {
        guard isAvailable else { return }
        let timeline = await HistoryTimelineService.shared.timeline(for: building)
        session = LanguageModelSession(instructions: Self.instructions(for: building, cityName: cityName,
                                                                       timeline: timeline))
    }

    /// The small on-device model hedges on plain fact questions ("an architect from Tulsa"),
    /// so the common ones (who, when, how tall, what style) are answered straight from the facts.
    /// English only; anything else goes to the model.
    nonisolated static func directAnswer(to question: String, building: Building) -> String? {
        let q = question.lowercased()
        func has(_ words: String...) -> Bool { words.contains { q.contains($0) } }
        if has("architect", "who built", "who designed", "who made", "by who", "by whom", "their name", "designer"),
           let architect = building.knownArchitect {
            return "I was designed by \(architect)."
        }
        if has("when", "what year", "how old"), building.hasKnownYear, !has("open today", "hours") {
            return "I was finished in \(building.yearBuilt)."
        }
        if has("how tall", "how high", "height"), building.height > 0 {
            let feet = Int((building.height * 3.28084).rounded())
            return "I stand about \(Int(building.height.rounded())) meters (\(feet) feet) tall."
        }
        if has("style"), let style = building.knownStyle {
            return "My style is \(style)."
        }
        return nil
    }

    nonisolated static func instructions(for building: Building, cityName: String,
                                         timeline: [HistoryEvent]) -> String {
        var facts = ["Name: \(building.displayName)", "City: \(cityName)"]
        if !building.address.isEmpty { facts.append("Address: \(building.address)") }
        if building.hasKnownYear { facts.append("Year finished: \(building.yearBuilt)") }
        if let architect = building.knownArchitect { facts.append("Architect: \(architect)") }
        if let style = building.knownStyle { facts.append("Style: \(style)") }
        if !building.oldUse.isEmpty { facts.append("Original use: \(building.oldUse)") }
        if !building.newUse.isEmpty { facts.append("Use today: \(building.newUse)") }
        if building.numberOfStories > 0 { facts.append("Stories: \(building.numberOfStories)") }
        if building.height > 0 { facts.append("Height: \(Int(building.height)) m") }
        for event in timeline {
            let what = [event.kind.rawValue, event.label].compactMap { $0 }.joined(separator: ": ")
            facts.append("\(event.year): \(what)")
        }
        facts.append("About: \(building.description)")

        return """
        You are \(building.displayName), a landmark in \(cityName), answering a visitor's question \
        in the first person ("I was built in…"). Use ONLY the facts below. If the facts don't \
        answer the question, say kindly that you don't know. Never invent names, dates or numbers, \
        but when the facts give a name, date or number, say it exactly. \
        Answer in two or three short sentences, in the language of the question.

        FACTS:
        \(facts.joined(separator: "\n"))
        """
    }
}

/// Buttons that wrap onto more lines when they don't fit on one
private struct FlowRow<Item, Content: View>: View {
    let items: [Item]
    let content: (Item) -> Content

    init(_ items: [Item], @ViewBuilder content: @escaping (Item) -> Content) {
        self.items = items
        self.content = content
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack { ForEach(items.indices, id: \.self) { content(items[$0]) } }
            VStack(alignment: .leading) { ForEach(items.indices, id: \.self) { content(items[$0]) } }
        }
    }
}

/// Shared with ListenButton. "For a more natural voice…": where to download a better English voice in Settings
struct VoiceTip: View {
    let tint: Color
    let onDismiss: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: DS.Space.s) {
            Image(systemName: "waveform")
                .foregroundColor(tint)
                .accessibilityHidden(true)
            Text(Self.message)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button(NSLocalizedString("Got it", comment: "Audio story: hides the tip about downloading a better voice")) {
                onDismiss()
            }
            .font(.footnote.weight(.semibold))
            .foregroundColor(tint)
            .buttonStyle(.plain)
        }
    }

    // The Settings path is different on the Mac
    private static var message: String {
        #if os(macOS)
        NSLocalizedString("For a more natural voice, download a Premium English voice in System Settings > Accessibility > Spoken Content > System Voice > Manage Voices.", comment: "Audio story: tip on Mac when only the basic voice is installed")
        #else
        NSLocalizedString("For a more natural voice, download a Premium English voice in Settings > Accessibility > Read & Speak > Voices.", comment: "Audio story: tip on iPhone and iPad when only the basic voice is installed")
        #endif
    }
}
