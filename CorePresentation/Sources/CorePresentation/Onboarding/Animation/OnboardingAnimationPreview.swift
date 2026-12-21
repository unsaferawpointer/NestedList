//
//  OnboardingAnimationPreview.swift
//  CorePresentation
//
//  Created by Anton Cherkasov on 20.11.2026.
//

import SwiftUI

@MainActor private struct OnboardingAnimationPreview {

	@State private var feature: Onboarding.Feature

	let isActive: Bool
	let showsFinalState: Bool

	init(scenario: Onboarding.Feature.Scenario, isActive: Bool = true, showsFinalState: Bool = false) {
		self.isActive = isActive
		self.showsFinalState = showsFinalState
		self._feature = State(initialValue: Onboarding.Feature(title: "", subtitle: "", scenario: scenario))
	}
}

// MARK: - View
extension OnboardingAnimationPreview: View {

	var body: some View {
		OnboardingSceneView(
			initial: showsFinalState ? feature.finalState : feature.initial,
			steps: showsFinalState ? [] : feature.steps,
			isActive: isActive
		)
			.id(feature.id)
			.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
			.environment(\.scenePhase, .active)
	}
}

#Preview("Subitems: add, collapse and expand") {
	OnboardingAnimationPreview(
		scenario: .subitems
	)
}

#Preview("Item customization") {
	OnboardingAnimationPreview(
		scenario: .customization
	)
}

#Preview("Mirrors") {
	OnboardingAnimationPreview(
		scenario: .mirrors
	)
}

#Preview("Focus and path navigation") {
	OnboardingAnimationPreview(scenario: .focus)
}

#Preview("Focus: reduced motion") {
	OnboardingAnimationPreview(scenario: .focus, isActive: false, showsFinalState: true)
}

#Preview("Reduced motion") {
	// The accessibility environment value is read-only. Preview its static result.
	OnboardingAnimationPreview(
		scenario: .mirrors,
		isActive: false,
		showsFinalState: true
	)
}

#Preview("Inactive scene") {
	OnboardingAnimationPreview(
		scenario: .subitems,
		isActive: false
	)
}
