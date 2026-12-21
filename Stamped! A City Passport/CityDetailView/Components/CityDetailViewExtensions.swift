//
//  SwiftUIView.swift
//  Stamped
//
//  Created by George Clinkscales on 2/1/26.
//

import SwiftUI
import PhotosUI

// MARK: - MAIN COMPONENTS
extension CityDetailView {
    
    @ViewBuilder
    var celebrationCover: some View {
        StampCelebrationView(
            cityName: viewModel.city.name,
            date: viewModel.completionDate,
            funFact: viewModel.city.details.funFact
        )
    }
    
    @ViewBuilder
    func travelDisclosure(title: String, value: String, icon: String, info: String, subTitle: String? = nil) -> some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: DS.Space.m) {
                HStack(alignment: .firstTextBaseline) {
                    Text(subTitle ?? "Information")
                        .font(.caption.bold())
                        .foregroundColor(.primary)
                    
                    Spacer()
                    
                    if title == "Language" { languageGreetingButton }
                    if title == "Currency" { currencySwapButton }
                }
                
                if title == "Currency" {
                    currencyConverterStack
                }
                
                Text(info)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                
                if title == "Currency" {
                    Text("Rates updated February 2026. Offline mode.")
                        .font(DS.Typography.fineprint)
                        .italic()
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(.vertical, DS.Space.s)
        } label: {
            HStack(alignment: .center, spacing: DS.Space.m) {
                Image(systemName: icon)
                    .foregroundColor(isHighContrast ? .primary : .adventureOrange)
                    .font(.subheadline)
                    .frame(width: DS.Size.s20)
                
                VStack(alignment: .leading, spacing: DS.Space.xxs) {
                    Text(title)
                        .font(.subheadline)
                        .foregroundColor(isHighContrast ? .primary : .secondary)
                        .dsTextFit()
                }
                
                Spacer(minLength: 8)
                
                Text(value)
                    .font(.subheadline.bold())
                    .multilineTextAlignment(.trailing)
                    .fixedSize(horizontal: false, vertical: true)
                    .layoutPriority(1)
            }
            .padding(.vertical, DS.Space.xs)
            .contentShape(Rectangle())
        }
        .padding()
    }
}
// MARK: - PRIVATE SUB-COMPONENTS
private extension CityDetailView {
    
    var languageGreetingButton: some View {
        Button(action: {
            let cleanGreeting = viewModel.city.country.localGreeting
                .replacingOccurrences(of: "\\(.*?\\)", with: "", options: .regularExpression)
                .trimmingCharacters(in: .whitespaces)
            
            if soundManager.isSpeaking {
                soundManager.stopSpeaking()
            } else {
                soundManager.speakGreeting(cleanGreeting, for: viewModel.city.country)
            }
            
            DS.Haptics.play(.tap)
        }) {
            HStack(spacing: DS.Space.s) {
                Image(systemName: soundManager.isSpeaking ? "speaker.wave.3.circle.fill" : "speaker.wave.2.circle.fill")
                    .modifier(BounceEffectModifier(shouldBounce: soundManager.isSpeaking))
                Text("Hear Greeting")
            }
            .font(.caption.bold())
            .foregroundColor(isHighContrast ? .primary : .adventureOrange)
        }
        .buttonStyle(.plain)
    }
    
    var currencySwapButton: some View {
        Button(action: {
            withAnimation(DS.Motion.Spring.standard) {
                viewModel.isSwapped.toggle()
            }
            DS.Haptics.play(.toggle)
        }) {
            Label(viewModel.isSwapped ? "Local → Home" : "Home → Local", systemImage: "arrow.left.arrow.right.circle")
                .font(.caption.bold())
        }
        .buttonStyle(.borderedProminent)
        .tint(isHighContrast ? .primary : .adventureOrange)
        .buttonBorderShape(.capsule)
    }
    
    var currencyConverterStack: some View {
        VStack(spacing: DS.Space.s) {
            HStack(alignment: .center, spacing: DS.Space.m) {
                // Input Side
                VStack(alignment: .leading, spacing: DS.Space.xs) {
                    Text(viewModel.isSwapped ? "Local (\(viewModel.city.details.currencyCode))" : "Home (\(viewModel.selectedHomeCurrency))")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                        .dsTextFit(lines: 1, scale: 0.8)
                    
                    TextField("1.00", text: $viewModel.userBaseAmount)
                        .keyboardType(.decimalPad)
                        .font(.title3.bold())
                        .padding(DS.Space.s)
                        .background(isHighContrast ? Color.clear : Color(.systemGray6))
                        .overlay(isHighContrast ? Rectangle().stroke(Color.primary, lineWidth: 2) : nil)
                        .cornerRadius(DS.Radius.chip)
                }
                
                Image(systemName: "equal")
                    .foregroundStyle(.tertiary)
                    .font(.body.bold())
                    .padding(.top, DS.Space.l)
                
                VStack(alignment: .trailing, spacing: DS.Space.xs) {
                    Text(viewModel.isSwapped ? "Home (\(viewModel.selectedHomeCurrency))" : "Local (\(viewModel.city.details.currencyCode))")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(.secondary)
                        .dsTextFit(lines: 1, scale: 0.8)
                    
                    Text(viewModel.convertAmount(viewModel.userBaseAmount))
                        .font(.title3.bold())
                        .foregroundColor(isHighContrast ? .primary : .adventureOrange)
                        .frame(height: DS.Size.tapTarget)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .dsTextFit(lines: 1, scale: 0.7)
                }
            }
        }
        .padding(DS.Space.m)
        .background(isHighContrast ? Color.clear : Color.adventureOrange.opacity(DS.Opacity.o5))
        .overlay(isHighContrast ? RoundedRectangle(cornerRadius: DS.Radius.small).stroke(Color.primary, lineWidth: 2) : nil)
        .cornerRadius(DS.Radius.medium)
    }
}


// MARK: - VERSION COMPATIBILITY MODIFIERS
struct BounceEffectModifier: ViewModifier {
    let shouldBounce: Bool
    /// Reduce Motion: the speaker icon stays still (the pulse modifiers only fade, so they stay)
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private var bounces: Bool { shouldBounce && !reduceMotion }

    func body(content: Content) -> some View {
        if #available(iOS 17.0, *) {
            content.symbolEffect(.bounce, options: .repeating, value: bounces)
        } else {
            content
                .scaleEffect(bounces ? 1.2 : 1.0)
                .animation(bounces ? DS.Motion.Loop.bounce : DS.Motion.standard, value: bounces)
        }
    }
}

struct PulseEffectModifier: ViewModifier {
    let isActive: Bool
    
    func body(content: Content) -> some View {
        if #available(iOS 17.0, *) {
            content.symbolEffect(.pulse, options: .repeating, value: isActive)
        } else {
            content
                .opacity(isActive ? DS.Opacity.o50 : 1.0)
                .animation(isActive ? DS.Motion.Loop.pulse : DS.Motion.standard, value: isActive)
        }
    }
}
