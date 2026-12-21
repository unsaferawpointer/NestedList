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

	@Test func featureSteps_keepAtMostFiveItemsThroughoutEveryScenario() {
		// Arrange
		let features = [feature(.subitems), feature(.customization), feature(.mirrors), feature(.focus)]

		// Act
		let states = features.flatMap { [$0.initial.items] + changeStates(of: $0) }

		// Assert
		#expect(states.allSatisfy { $0.count <= 5 })
		#expect(features.allSatisfy { $0.finalState.items.count == 5 })
	}

	@Test func featureSteps_keepExpandedSectionsPopulatedThroughoutEveryScenario() {
		// Arrange
		let features = [feature(.subitems), feature(.customization), feature(.mirrors), feature(.focus)]

		// Act
		let states = features.flatMap { [$0.initial.items] + changeStates(of: $0) }

		// Assert
		for state in states {
			for index in state.indices where state[index].state == .expanded {
				let next = state.dropFirst(index + 1).first
				#expect(next.map { $0.level > state[index].level } == true)
			}
		}
	}

	@Test func features_useDifferentListsForTheirDemonstrations() {
		// Arrange
		let subitems = feature(.subitems)
		let customization = feature(.customization)
		let mirrors = feature(.mirrors)

		// Act
		let subitemsRoots = subitems.initial.items.filter { $0.level == 0 }.map(\.id)
		let customizationRoots = customization.initial.items.filter { $0.level == 0 }.map(\.id)
		let mirrorsRoots = mirrors.initial.items.filter { $0.level == 0 }.map(\.id)

		// Assert
		#expect(subitemsRoots == [String.appUpdate])
		#expect(customizationRoots == [String.projects, String.today])
		#expect(mirrorsRoots == [String.appUpdate, String.today])
		#expect(subitems.initial != customization.initial)
		#expect(customization.initial != mirrors.initial)
		#expect(subitems.initial != mirrors.initial)
		#expect(subitems.initial.item(id: String.releaseChecklist) == nil)
		#expect(customization.initial.item(id: String.releaseChecklist)?.title.strikethrough == false)
		#expect(mirrors.initial.item(id: String.releaseChecklist)?.title.strikethrough == false)
	}

	@Test func featureSteps_preserveUniqueIdentifiersInEveryState() {
		// Arrange
		let features = [feature(.subitems), feature(.customization), feature(.mirrors), feature(.focus)]

		// Act
		let states = features.flatMap { [$0.initial.items] + changeStates(of: $0) }

		// Assert
		#expect(states.allSatisfy { Set($0.map(\.id)).count == $0.count })
	}

	@Test(arguments: [Onboarding.Feature.Scenario.subitems, .customization, .mirrors, .focus])
	func steps_produceStableFinalStates(scenario: Onboarding.Feature.Scenario) {
		// Arrange
		let sut = feature(scenario)

		// Act
		let final = Onboarding.Step.finalState(from: sut.initial, steps: sut.steps)
		let repeated = Onboarding.Step.finalState(from: sut.initial, steps: sut.steps)

		// Assert
		#expect(final == repeated)
		#expect(final == sut.finalState)
		#expect(!sut.steps.isEmpty)
		#expect(sut.steps.last?.duration == .seconds(2))
		#expect(sut.steps.last?.transform == nil)
		#expect(final.items.allSatisfy { !$0.title.showsCaret })
		#expect(Set(final.items.map(\.id)).count == final.items.count)
		#expect(sut.initial.items.allSatisfy { !$0.isSelected && !$0.title.showsCaret })
	}

	@Test(arguments: [Onboarding.Feature.Scenario.subitems, .customization, .mirrors, .focus])
	func fixture_preservesNamedIdentifiersAcrossCreations(scenario: Onboarding.Feature.Scenario) {
		// Arrange
		let first = OnboardingItemsFactory.makeItems(for: scenario)

		// Act
		let second = OnboardingItemsFactory.makeItems(for: scenario)

		// Assert
		#expect(first == second)
		#expect(Set(first.map(\.id)).count == first.count)
	}

	@Test(arguments: [Onboarding.Feature.Scenario.subitems, .customization, .mirrors, .focus])
	func steps_useIdentifiersWhenTitlesAreRenamedOrDuplicated(scenario: Onboarding.Feature.Scenario) {
		// Arrange
		var initial = feature(scenario).initial
		initial.setTitle("Renamed item", for: initial.items.map(\.id))

		// Act
		let steps = makeSteps(for: scenario, initial: initial)
		let final = Onboarding.Step.finalState(from: initial, steps: steps)

		// Assert
		for original in initial.items {
			if scenario == .mirrors && original.id == String.releaseChecklist {
				continue
			}
			#expect(final.item(id: original.id)?.title.value == "Renamed item")
		}
		switch scenario {
		case .subitems:
			#expect(final.item(id: String.releaseChecklist)?.title.value == OnboardingItemsLocalization().releaseChecklistTitle)
		case .customization:
			#expect(final.item(id: String.projects)?.icon.name == .squareStack)
			#expect(final.item(id: String.today)?.icon == .init(name: .calendar, token: .red))
			#expect(final.item(id: String.releaseChecklist)?.title.strikethrough == true)
		case .mirrors:
			#expect(final.item(id: String.releaseChecklist)?.title.value == OnboardingItemsLocalization().releaseChecklistForLaunchTitle)
			#expect(final.item(id: String.releaseChecklist)?.title == final.item(id: String.releaseChecklistMirror)?.title)
		case .focus:
			#expect(final.focusPath.map(\.title.value) == ["Renamed item"])
		}
	}
}

// MARK: - Subitems scenario
extension OnboardingStepsTests {

	@Test func subitems_insertsSelectedSubitemAndTypesEveryCharacter() throws {
		// Arrange
		let sut = feature(.subitems)
		let parent = try #require(sut.initial.items.first { $0.id == String.appUpdate })
		let text = OnboardingItemsLocalization().releaseChecklistTitle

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
		#expect(restored.first { $0.id == String.releaseChecklist }?.title.value == OnboardingItemsLocalization().releaseChecklistTitle)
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
		#expect(completed.title.value == OnboardingItemsLocalization().releaseChecklistTitle)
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
		let text = OnboardingItemsLocalization().releaseChecklistForLaunchTitle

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

// MARK: - Focus scenario
extension OnboardingStepsTests {

	@Test func focus_showsOnlyDescendantsAndReturnsThroughTheAncestorPath() throws {
		// Arrange
		let sut = feature(.focus)

		// Act
		var state = sut.initial
		let states = sut.steps.compactMap { step -> OnboardingList? in
			guard let transform = step.transform else { return nil }
			transform(&state)
			return state
		}
		let selected = try #require(states.first)
		let focused = try #require(states.first { $0.focusedID == String.appUpdate })
		let pathSelectionIndex = try #require(states.firstIndex { state in
			state.focusPath.contains { $0.id == String.projects && $0.isSelected }
		})
		let pathSelection = states[pathSelectionIndex]
		let returned = try #require(states.last)

		// Assert
		#expect(selected.items.filter(\.isSelected).map(\.id) == [String.appUpdate])
		#expect(focused.focusPath.map(\.id) == [String.projects, String.appUpdate])
		#expect(focused.visibleItems.map(\.id) == [String.releaseNotes, String.testVersion])
		#expect(focused.visibleItems.allSatisfy { $0.level == 0 && !$0.isSelected })
		#expect(pathSelection.focusedID == String.appUpdate)
		#expect(pathSelection.focusPath.filter(\.isSelected).map(\.id) == [String.projects])
		#expect(pathSelection.visibleItems.allSatisfy { !$0.isSelected })
		#expect(states.dropFirst(pathSelectionIndex + 1).first?.focusedID == String.projects)
		#expect(returned.focusPath.map(\.id) == [String.projects])
		#expect(returned.focusPath.allSatisfy { !$0.isSelected })
		#expect(returned.visibleItems.map(\.id) == [String.appUpdate, String.releaseNotes, String.testVersion])
		#expect(returned.visibleItems.map(\.level) == [0, 1, 1])
		#expect(returned.items == sut.initial.items)
		#expect(sut.finalState == returned)
	}
}

// MARK: - Nested data structs
private extension OnboardingStepsTests {

	func feature(_ scenario: Onboarding.Feature.Scenario) -> Onboarding.Feature {
		Onboarding.Feature(title: "Title", subtitle: "Subtitle", scenario: scenario)
	}

	func makeSteps(for scenario: Onboarding.Feature.Scenario, initial: OnboardingList) -> [Onboarding.Step<OnboardingList>] {
		switch scenario {
		case .subitems:
			Onboarding.makeSubitemsSteps(initial: initial)
		case .customization:
			Onboarding.makeCustomizationSteps()
		case .mirrors:
			Onboarding.makeMirrorsSteps(initial: initial)
		case .focus:
			Onboarding.makeFocusSteps()
		}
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
