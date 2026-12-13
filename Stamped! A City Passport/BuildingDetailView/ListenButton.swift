//
//  ListenButton.swift
//  Stamped! A City Passport
//
//  The "Listen" / "Stop" button on a landmark page (iPhone, iPad and Mac). The player itself,
//  AudioStoryPlayer, is shared with the Vision Pro app; this button uses the iPhone design system.
//

import SwiftUI

/// The "Listen" / "Stop" button above a landmark's story
struct ListenButton: View {
    let building: Building
    let tint: Color
    @ObservedObject private var player = AudioStoryPlayer.shared
    /// Set once the person taps Listen with only the basic voice installed
    @State private var showVoiceTip = false
    /// "Got it" hides the voice tip for good
    @AppStorage("listenVoiceTipDismissed") private var voiceTipDismissed = false

    var body: some View {
        let playing = player.isPlaying(building)
        VStack(alignment: .leading, spacing: DS.Space.s) {
            Button {
                HapticManager.shared.trigger(.selection)
                player.toggle(building)
                if !voiceTipDismissed && !player.hasRecording(building) && AudioStoryPlayer.hasOnlyBasicVoice {
                    showVoiceTip = true
                }
            } label: {
                Label(playing ? NSLocalizedString("Stop", comment: "Audio story: stops reading the landmark's story aloud")
                              : NSLocalizedString("Listen", comment: "Audio story: reads the landmark's story aloud"),
                      systemImage: playing ? "stop.fill" : "speaker.wave.2.fill")
            }
            .buttonStyle(DSPillButtonStyle(tint: tint))
            .accessibilityHint(playing ? "" : NSLocalizedString("Reads this landmark's story aloud in English", comment: "Audio story: VoiceOver hint for Listen"))

            if showVoiceTip && !voiceTipDismissed {
                VoiceTip(tint: tint) { voiceTipDismissed = true }
            }
        }
        // Fetch the recording of this city's stories while the person reads the page
        .task(id: building.id) { player.prepare(for: building) }
    }
}

