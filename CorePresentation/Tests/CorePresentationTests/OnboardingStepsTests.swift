//
//  OnboardingStepsTests.swift
//  CorePresentation
//
//  Created by Anton Cherkasov on 13.12.2026.
//

import Foundation
import Testing
@testable import CorePresentation

@MainActor struct OnboardingStepsTests { }

// MARK: - Reference scenarios
extension OnboardingStepsTests {

	@Test func featureSteps_preserveUniqueIdentifiersInEveryState() {
		// Arrange
		let features = [feature(.subitems), feature(.customization), feature(.mirrors)]

		// Act
		let states = features.flatMap { [$0.initial.items] + changeStates(of: $0) }

		// Assert
		#expect(states.allSatisfy { Set($0.map(\.id)).count == $0.count })
	}

	@Test func steps_preserveContinuityAndProduceStableFinalStates() {
		// Arrange
		let fixture = OnboardingList(items: OnboardingItemsFactory.makeItems())

		// Act
		let subitems = Onboarding.makeSubitemsSteps(initial: fixture)
		let subitemsFinal = Onboarding.Step.finalState(from: fixture, steps: subitems)
		let customization = Onboarding.makeCustomizationSteps()
		let customizationFinal = Onboarding.Step.finalState(from: subitemsFinal, steps: customization)
		let mirrors = Onboarding.makeMirrorsSteps(initial: customizationFinal)
		let mirrorsFinal = Onboarding.Step.finalState(from: customizationFinal, steps: mirrors)

		// Assert
		#expect(subitemsFinal.items.count == fixture.items.count + 1)
		#expect(customizationFinal.items.map(\.id) == subitemsFinal.items.map(\.id))
		#expect(mirrorsFinal.items.count == customizationFinal.items.count + 1)
		#expect(mirrorsFinal.items.map(\.id).filter { $0 != String.releaseChecklistMirror } == customizationFinal.items.map(\.id))
		#expect(Onboarding.Step.finalState(from: fixture, steps: subitems) == subitemsFinal)
		#expect(Onboarding.Step.finalState(from: customizationFinal, steps: mirrors) == mirrorsFinal)
		for steps in [subitems, customization, mirrors] {
			#expect(!steps.isEmpty)
			#expect(steps.last?.duration == .seconds(2))
			#expect(steps.last?.transform == nil)
		}
		for final in [subitemsFinal, customizationFinal, mirrorsFinal] {
			#expect(final.items.allSatisfy { !$0.title.showsCaret })
			#expect(Set(final.items.map(\.id)).count == final.items.count)
		}
		#expect(subitemsFinal.items.allSatisfy { !$0.isSelected })
		#expect(customizationFinal.items.allSatisfy { !$0.isSelected })
	}

	@Test func fixture_preservesNamedIdentifiersAcrossCreations() {
		// Arrange
		let first = OnboardingItemsFactory.makeItems()
		let identifiers = [String.projects, String.appUpdate, String.today]

		// Act
		let second = OnboardingItemsFactory.makeItems()

		// Assert
		for id in identifiers {
			#expect(first.filter { $0.id == id }.count == 1)
			#expect(second.filter { $0.id == id }.count == 1)
			#expect(first.first { $0.id == id } == second.first { $0.id == id })
		}
	}

	@Test func steps_useIdentifiersWhenTitlesAreRenamedOrDuplicated() {
		// Arrange
		var fixture = OnboardingList(items: OnboardingItemsFactory.makeItems())
		fixture.setTitle("Renamed item", for: fixture.items.map(\.id))

		// Act
		let subitems = Onboarding.makeSubitemsSteps(initial: fixture)
		let subitemsFinal = Onboarding.Step.finalState(from: fixture, steps: subitems)
		let customized = Onboarding.Step.finalState(from: subitemsFinal, steps: Onboarding.makeCustomizationSteps())
		let final = Onboarding.Step.finalState(from: customized, steps: Onboarding.makeMirrorsSteps(initial: customized))

		// Assert
		#expect(final.items.first { $0.id == String.projects }?.icon == .init(name: .squareStack, token: .primary))
		#expect(final.items.first { $0.id == String.today }?.icon == .init(name: .calendar, token: .red))
		#expect(final.items.first { $0.id == String.releaseChecklist }?.title.value == "Prepare release checklist for launch")
		for original in fixture.items {
			#expect(final.items.first { $0.id == original.id }?.title == original.title)
		}
	}

}

// MARK: - Subitems scenario
extension OnboardingStepsTests {

	@Test func subitems_insertsSelectedSubitemAndTypesEveryCharacter() throws {
		// Arrange
		let sut = feature(.subitems)
		let parent = try #require(sut.initial.items.first { $0.id == String.appUpdate })
		let text = "Prepare release checklist"

		// Act
		let states = changeStates(of: sut)
		let insertion = try #require(states.first)
		let newItem = try #require(insertion.first { $0.id == String.releaseChecklist })
		let typedItems = states.compactMap { state in
			state.first { $0.id == newItem.id && $0.title.showsCaret }
		}

		// Assert
		let parentIndex = try #require(insertion.firstIndex { $0.id == parent.id })
		#expect(insertion[parentIndex + 1].id == newItem.id)
		#expect(newItem.level == parent.level + 1)
		#expect(newItem.title.value.isEmpty)
		#expect(typedItems.allSatisfy { $0.isSelected })
		#expect(typedItems.map(\.title.value) == [""] + text.indices.map { String(text[...$0]) })
		#expect(sut.finalState.items.first { $0.id == newItem.id }?.title.value == text)
		#expect(sut.finalState.items.first { $0.id == newItem.id }?.title.strikethrough == false)
		for original in sut.initial.items {
			#expect(sut.finalState.items.first { $0.id == original.id } == original)
		}
	}

	@Test func subitems_collapsesAndRestoresAllDescendantsWithTheirIdentities() throws {
		// Arrange
		let sut = feature(.subitems)
		let parentID = String.appUpdate
		let descendants = sut.initial.descendants(of: parentID)
		let hiddenIDs = Set(descendants.map(\.id) + [String.releaseChecklist])

		// Act
		let states = changeStates(of: sut)
		let collapseIndex = try #require(states.firstIndex { state in
			state.first { $0.id == parentID }?.state == .collapsed
		})
		let collapsed = states[collapseIndex]
		let restored = try #require(states.dropFirst(collapseIndex + 1).first)

		// Assert
		#expect(collapsed.allSatisfy { !hiddenIDs.contains($0.id) })
		#expect(collapsed.first { $0.id == parentID }?.isSelected == true)
		#expect(collapsed.map(\.id) == sut.initial.items.filter { !hiddenIDs.contains($0.id) }.map(\.id))
		#expect(restored == sut.finalState.items)
		#expect(restored.first { $0.id == parentID }?.state == .expanded)
		#expect(restored.filter { hiddenIDs.contains($0.id) }.map(\.id) == [String.releaseChecklist] + descendants.map(\.id))
		#expect(restored.first { $0.id == String.releaseChecklist }?.title.value == "Prepare release checklist")
		#expect(states.allSatisfy { $0.allSatisfy { $0.id != String.releaseChecklistMirror } })
	}
}

// MARK: - Customization scenario
extension OnboardingStepsTests {

	@Test func customization_updatesProjectsThenTodayWithoutChangingHierarchy() throws {
		// Arrange
		let sut = feature(.customization)
		let projects = try #require(sut.initial.items.first { $0.id == String.projects })
		let today = try #require(sut.initial.items.first { $0.id == String.today })
		let customizedIDs = Set([projects.id, today.id, String.releaseChecklist])

		// Act
		let states = changeStates(of: sut)
		let projectsSelectionIndex = try #require(states.firstIndex { $0.contains { $0.id == projects.id && $0.isSelected } })
		let todaySelectionIndex = try #require(states.firstIndex { $0.contains { $0.id == today.id && $0.isSelected } })
		let projectsIconIndex = try #require(states.firstIndex { state in
			state.first { $0.id == projects.id }?.icon == .init(name: .squareStack, token: .primary)
		})
		let calendarIndex = try #require(states.firstIndex { state in
			state.first { $0.id == today.id }?.icon.name == .calendar
		})
		let redIndex = try #require(states.firstIndex { state in
			state.first { $0.id == today.id }?.icon == .init(name: .calendar, token: .red)
		})

		// Assert
		#expect(projects.icon == .init(name: nil, token: .primary))
		#expect(today.icon == .init(name: nil, token: .primary))
		#expect(projectsSelectionIndex < projectsIconIndex)
		#expect(projectsIconIndex < todaySelectionIndex)
		#expect(todaySelectionIndex < calendarIndex)
		#expect(calendarIndex < redIndex)
		#expect(states[projectsSelectionIndex].first { $0.id == today.id } == today)
		#expect(states[todaySelectionIndex].first { $0.id == projects.id }?.icon.name == .squareStack)
		#expect(states.allSatisfy { $0.filter(\.isSelected).count <= 1 })
		#expect(states.allSatisfy { $0.map(\.id) == sut.initial.items.map(\.id) })
		#expect(states.allSatisfy { $0.map(\.level) == sut.initial.items.map(\.level) })
		#expect(states.allSatisfy { $0.first { $0.id == projects.id }?.icon.appearence == projects.icon.appearence })
		for original in sut.initial.items where !customizedIDs.contains(original.id) {
			#expect(sut.finalState.items.first { $0.id == original.id } == original)
		}
	}

	@Test func customization_completesChecklistAfterSettingIconsAndColor() throws {
		// Arrange
		let sut = feature(.customization)

		// Act
		let states = changeStates(of: sut)
		let appearanceIndex = try #require(states.firstIndex { state in
			state.first { $0.id == String.today }?.icon == .init(name: .calendar, token: .red)
		})
		let completionIndex = try #require(states.firstIndex { state in
			state.contains { $0.id == String.releaseChecklist && $0.title.strikethrough }
		})
		let completed = try #require(sut.finalState.items.first { $0.id == String.releaseChecklist })

		// Assert
		#expect(appearanceIndex < completionIndex)
		#expect(completed.title.value == "Prepare release checklist")
		#expect(completed.title.strikethrough)
		#expect(completed.title.colorToken == .disabledText)
		#expect(completed.icon.appearence == .monochrome(token: .tertiary))
		#expect(states[completionIndex].first { $0.id == completed.id }?.isSelected == true)
		#expect(sut.finalState.items.allSatisfy { !$0.isSelected && !$0.title.showsCaret })
	}
}

// MARK: - Mirrors scenario
extension OnboardingStepsTests {

	@Test func mirrors_preparesBothRowsImmediatelyBeforeTyping() throws {
		// Arrange
		let sut = feature(.mirrors)
		let fixture = sut.initial
		let sourceID = String.releaseChecklist
		let mirrorID = String.releaseChecklistMirror

		// Act
		var prepared = fixture
		let first = try #require(sut.steps.first)
		let transform = try #require(first.transform)
		transform(&prepared)
		let original = try #require(prepared.items.first { $0.id == sourceID })
		let mirror = try #require(prepared.items.first { $0.id == mirrorID })
		let todayIndex = try #require(prepared.items.firstIndex { $0.id == String.today })

		// Assert
		#expect(first.duration == nil)
		#expect(Set(prepared.items.filter(\.isSelected).map(\.id)) == Set([sourceID, mirrorID]))
		#expect(original.title == mirror.title)
		#expect(original.title.value.isEmpty)
		#expect(original.title.showsCaret)
		#expect(!original.title.strikethrough)
		#expect(original.title.colorToken == .primary)
		#expect(original.icon.appearence == .monochrome(token: .primary))
		#expect(mirror.icon.name == .linkPoint)
		#expect(prepared.items[todayIndex + 1].id == mirrorID)
		#expect(mirror.level == prepared.items[todayIndex].level + 1)
		#expect(mirror.state == .leaf)
		#expect(!mirror.showsTrailingDisclosure)
		for row in fixture.items where row.id != sourceID {
			#expect(prepared.items.first { $0.id == row.id } == row)
		}
	}

	@Test func mirrors_typesInBothRowsThenStrikesThroughTogether() throws {
		// Arrange
		let sut = feature(.mirrors)
		let sourceID = String.releaseChecklist
		let mirrorID = String.releaseChecklistMirror
		let text = "Prepare release checklist for launch"

		// Act
		let states = changeStates(of: sut)
		let completionIndex = try #require(states.firstIndex { state in
			state.first { $0.id == sourceID }?.title.strikethrough == true
		})
		let typedValues = states.filter { state in
			state.first { $0.id == sourceID }?.title.showsCaret == true
		}
		let finishedTyping = states[completionIndex - 1]

		// Assert
		#expect(typedValues.compactMap { $0.first { $0.id == sourceID }?.title.value } == [""] + text.indices.map { String(text[...$0]) })
		#expect(finishedTyping.first { $0.id == sourceID }?.title.value == text)
		#expect(finishedTyping.first { $0.id == sourceID }?.title.showsCaret == false)
		#expect(finishedTyping.first { $0.id == sourceID }?.title.strikethrough == false)
		let prepared = try #require(states.first)
		for state in states {
			let source = try #require(state.first { $0.id == sourceID })
			let mirror = try #require(state.first { $0.id == mirrorID })
			#expect(source.title == mirror.title)
			#expect(source.icon.appearence == mirror.icon.appearence)
			#expect(Set(state.filter(\.isSelected).map(\.id)) == Set([sourceID, mirrorID]))
			#expect(state.map(\.id) == prepared.map(\.id))
			for row in prepared where row.id != sourceID && row.id != mirrorID {
				#expect(state.first { $0.id == row.id } == row)
			}
		}
		for id in [sourceID, mirrorID] {
			let final = try #require(sut.finalState.items.first { $0.id == id })
			#expect(final.title.value == text)
			#expect(final.title.strikethrough)
			#expect(final.title.colorToken == .disabledText)
			#expect(final.icon.appearence == .monochrome(token: .tertiary))
			#expect(!final.title.showsCaret)
		}
	}
}

// MARK: - Nested data structs
private extension OnboardingStepsTests {

	func feature(_ scenario: Onboarding.Feature.Scenario) -> Onboarding.Feature {
		Onboarding.Feature(title: "Title", subtitle: "Subtitle", scenario: scenario)
	}

	func changeStates(of feature: Onboarding.Feature) -> [[OnboardingItem]] {
		var list = feature.initial
		return feature.steps.compactMap { step in
			guard let transform = step.transform else { return nil }
			transform(&list)
			return list.items
		}
	}
}
