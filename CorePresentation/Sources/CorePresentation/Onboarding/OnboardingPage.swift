import SwiftUI

@MainActor struct OnboardingPage {

	#if os(iOS)
	@Environment(\.horizontalSizeClass) private var horizontalSizeClass
	@Environment(\.verticalSizeClass) private var verticalSizeClass
	#endif

	let feature: Onboarding.Feature
	var isActive = true
}

// MARK: - View
extension OnboardingPage: View {

	var body: some View {
		VStack(spacing: 0) {
			illustration
			textContent
		}
		.frame(maxWidth: .infinity, maxHeight: .infinity)
	}
}

// MARK: - Private properties
private extension OnboardingPage {

	var illustration: some View {
		OnboardingSceneView(initial: feature.initial, steps: feature.steps, isActive: isActive)
			.environment(\.itemScale, illustrationScale)
			.id(feature.id)
			.padding(.horizontal, 24)
			.frame(maxWidth: .infinity, maxHeight: .infinity)
			#if os(macOS)
			.background(Color(nsColor: .textBackgroundColor))
			#endif
	}

	var illustrationScale: CGFloat {
		#if os(iOS)
		horizontalSizeClass == .regular && verticalSizeClass == .regular ? 1.5 : 1.2
		#else
		2
		#endif
	}

	var textContent: some View {
		VStack(spacing: 8) {
			Text(feature.title)
				.font(.title.bold())
				.foregroundStyle(.primary)
				.accessibilityAddTraits(.isHeader)

			Text(feature.subtitle)
				.font(.title3)
				.foregroundStyle(.secondary)
		}
		.fixedSize(horizontal: false, vertical: true)
		.multilineTextAlignment(.center)
		.frame(maxWidth: .infinity)
		.padding(.horizontal, 40)
		.padding(.vertical, 24)
		.frame(maxWidth: 640)
		.frame(maxWidth: .infinity)
	}
}

@MainActor private struct OnboardingPagePreview {

	@State private var feature: Onboarding.Feature

	init(title: String, subtitle: String, scenario: Onboarding.Feature.Scenario) {
		self._feature = State(initialValue: Onboarding.Feature(title: title, subtitle: subtitle, scenario: scenario))
	}
}

// MARK: - View
extension OnboardingPagePreview: View {

	var body: some View {
		OnboardingPage(feature: feature)
			.environment(\.scenePhase, .active)
			#if os(macOS)
			.frame(width: 680, height: 540)
			.background(.ultraThickMaterial)
			#endif
	}
}

#Preview("Subitems page") {
	OnboardingPagePreview(
		title: "Organize with subitems",
		subtitle: "Create nested lists and collapse branches to focus on what matters.",
		scenario: .subitems
	)
}

#Preview("Customization page") {
	OnboardingPagePreview(
		title: "Make every item yours",
		subtitle: "Choose icons and colors, and cross off completed tasks.",
		scenario: .customization
	)
}

#Preview("Mirrors page") {
	OnboardingPagePreview(
		title: "Keep items in sync",
		subtitle: "Edit an item in one place and see its mirrors update together.",
		scenario: .mirrors
	)
}

#Preview("Focus page") {
	OnboardingPagePreview(
		title: OnboardingLocalization.focusTitle,
		subtitle: OnboardingLocalization.focusSubtitle,
		scenario: .focus
	)
}
