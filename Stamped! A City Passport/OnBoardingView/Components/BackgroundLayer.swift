//
//  SwiftUIView.swift
//  Stamped!
//
//  Created by George Clinkscales on 1/27/26.
//
import SwiftUI

public struct BackgroundLayer: View {
    @ObservedObject var viewModel: OnboardingViewModel
    let isHighContrast: Bool
    let shouldReduceMotion: Bool

    public init(viewModel: OnboardingViewModel, isHighContrast: Bool, shouldReduceMotion: Bool) {
        self.viewModel = viewModel
        self.isHighContrast = isHighContrast
        self.shouldReduceMotion = shouldReduceMotion
    }

    public var body: some View {
        ZStack {
            if isHighContrast {
                Color.black
            } else {
                // One flat brand tint over black, not a fade between hues
                Color.black
                    .overlay(DS.Palette.accent.opacity(DS.Opacity.o30))
            }
        }
        .ignoresSafeArea()
        .animation(shouldReduceMotion ? .none : DS.Motion.Ease.inOut80, value: viewModel.currentPage)
    }
}

