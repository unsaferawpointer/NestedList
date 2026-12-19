import Testing
@testable import CorePresentation

@MainActor struct OnboardingFactoryTests { }

// MARK: - Animated feature preparation
extension OnboardingFactoryTests {

	@Test func build_createsThreeFeaturesWithTheirSpecificSteps() throws {
		// Arrange
		let expectedIDs = ["structured_lists_intro", "customize_items_intro", "mirrors_intro"]

		// Act
		let result = OnboardingFactory.build()

		// Assert
		#expect(result.map(\.id) == expectedIDs)
		#expect(result.map(\.title) == [OnboardingLocalization.subitemsTitle, OnboardingLocalization.customizationTitle, OnboardingLocalization.mirrorsTitle])
		#expect(result.allSatisfy { !$0.subtitle.isEmpty && !$0.steps.isEmpty })
		#expect(Set(result.map(\.id)).count == 3)
		let subitems = try #require(result.first)
		let customization = try #require(result.dropFirst().first)
		let mirrors = try #require(result.last)
		#expect(subitems.initial.items.count == 4)
		#expect(subitems.finalState.items.count == 5)
		#expect(customization.initial.items.count == 5)
		#expect(customization.finalState.items.first { $0.id == String.projects }?.icon.name == .squareStack)
		#expect(customization.finalState.items.first { $0.id == String.today }?.icon == .init(name: .calendar, token: .red))
		#expect(customization.finalState.items.first { $0.id == String.releaseChecklist }?.title.strikethrough == true)
		#expect(customization.finalState.items.count == 5)
		#expect(mirrors.initial.items.count == 4)
		#expect(mirrors.finalState.items.count == 5)
		#expect(!mirrors.initial.items.contains { $0.id == String.releaseChecklistMirror })
		#expect(mirrors.finalState.items.first { $0.id == String.releaseChecklistMirror }?.title.value == OnboardingItemsLocalization().releaseChecklistForLaunchTitle)
	}

	@Test func feature_keepsInitialStateAndStepsOnCopy() {
		// Arrange
		let feature = Onboarding.Feature(
			id: "mirrors_update",
			title: "Mirrors",
			subtitle: "Shared content",
			scenario: .mirrors
		)

		// Act
		let copy = feature

		// Assert
		#expect(copy.id == "mirrors_update")
		#expect(copy.title == "Mirrors")
		#expect(copy.subtitle == "Shared content")
		#expect(copy.id == feature.id)
		#expect(copy.initial == feature.initial)
		#expect(copy.finalState == feature.finalState)
		#expect(copy.steps.map(\.duration) == feature.steps.map(\.duration))
	}

}
