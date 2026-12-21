//
//  OnboardingListTests.swift
//  CorePresentation
//
//  Created by Anton Cherkasov on 13.12.2026.
//

import Testing
@testable import CorePresentation

@MainActor struct OnboardingListTests { }

// MARK: - Reading
extension OnboardingListTests {

	@Test func descendants_stopAtTheNextSiblingAndPreserveNestedOrder() {
		// Arrange
		let parent = item("parent", level: 1)
		let child = item("child", level: 2)
		let grandchild = item("grandchild", level: 3)
		let sibling = item("sibling", level: 1)
		let otherChild = item("other-child", level: 2)
		let sut = OnboardingList(items: [parent, child, grandchild, sibling, otherChild])

		// Act
		let descendants = sut.descendants(of: parent.id)
		let missing = sut.item(id: "missing")

		// Assert
		#expect(descendants == [child, grandchild])
		#expect(sut.item(id: sibling.id) == sibling)
		#expect(missing == nil)
	}
}

// MARK: - Content and appearance
extension OnboardingListTests {

	@Test func edits_targetIDsAmongReorderedItemsWithDuplicateTitles() {
		// Arrange
		let first = item("first")
		let second = item("second")
		let untouched = item("untouched")
		let initial = [untouched, second, first]
		var sut = OnboardingList(items: initial)

		// Act
		sut.setTitle("Changed", for: [first.id, second.id])
		sut.setCaretVisible(true, for: [second.id])
		sut.setIcon(.calendar, for: first.id)
		sut.setIconColor(.red, for: first.id)

		// Assert
		#expect(sut.items.map(\.id) == initial.map(\.id))
		#expect(sut.item(id: first.id)?.title.value == "Changed")
		#expect(sut.item(id: first.id)?.title.showsCaret == false)
		#expect(sut.item(id: first.id)?.icon == .init(name: .calendar, token: .red))
		#expect(sut.item(id: second.id)?.title.value == "Changed")
		#expect(sut.item(id: second.id)?.title.showsCaret == true)
		#expect(sut.item(id: second.id)?.icon == second.icon)
		#expect(sut.item(id: untouched.id) == untouched)
	}

	@Test func completion_updatesAndRestoresTextAndIconAppearance() throws {
		// Arrange
		let target = item("target")
		let untouched = item("untouched")
		var sut = OnboardingList(items: [target, untouched])

		// Act
		sut.setCompleted(true, for: [target.id])
		let completed = try #require(sut.item(id: target.id))
		sut.setCompleted(false, for: [target.id])

		// Assert
		#expect(completed.title.strikethrough)
		#expect(completed.title.colorToken == .disabledText)
		#expect(completed.icon.appearence == .monochrome(token: .tertiary))
		#expect(sut.item(id: target.id) == target)
		#expect(sut.item(id: untouched.id) == untouched)
	}
}

// MARK: - Selection
extension OnboardingListTests {

	@Test func selection_replacesTheSelectedIDsAndCanBeCleared() {
		// Arrange
		let first = item("first")
		let second = item("second", selected: true)
		let third = item("third")
		var sut = OnboardingList(items: [third, second, first])

		// Act
		sut.select(ids: [first.id, third.id])
		let selected = sut.items.filter(\.isSelected).map(\.id)
		sut.select(ids: [])

		// Assert
		#expect(selected == [third.id, first.id])
		#expect(sut.items.allSatisfy { !$0.isSelected })
		#expect(sut.items.map(\.id) == [third.id, second.id, first.id])
	}
}

// MARK: - Hierarchy
extension OnboardingListTests {

	@Test func insertion_placesTheChildAfterItsParentAtTheCorrectLevel() {
		// Arrange
		let parent = item("parent", level: 2, state: .collapsed)
		let unrelated = item("unrelated")
		let child = item("child", level: 9, selected: true)
		var sut = OnboardingList(items: [parent, unrelated])

		// Act
		sut.insert(child, under: parent.id)

		// Assert
		#expect(sut.items.map(\.id) == [parent.id, child.id, unrelated.id])
		#expect(sut.item(id: child.id)?.level == parent.level + 1)
		#expect(sut.item(id: child.id)?.isSelected == true)
		#expect(sut.item(id: parent.id)?.state == .expanded)
		#expect(sut.item(id: unrelated.id) == unrelated)
	}

	@Test func removalAndRestoration_preserveTheBranchAndUnrelatedItems() {
		// Arrange
		let parent = item("parent", state: .expanded)
		let child = item("child", level: 1)
		let grandchild = item("grandchild", level: 2)
		let unrelated = item("unrelated")
		let initial = [parent, child, grandchild, unrelated]
		var sut = OnboardingList(items: initial)
		let branch = sut.descendants(of: parent.id)

		// Act
		sut.setExpanded(false, for: parent.id)
		sut.remove(ids: branch.map(\.id))
		let collapsed = sut.items
		sut.insert(branch, after: parent.id)
		sut.setExpanded(true, for: parent.id)

		// Assert
		#expect(collapsed.map(\.id) == [parent.id, unrelated.id])
		#expect(collapsed.first?.state == .collapsed)
		#expect(sut.items == initial)
	}
}

// MARK: - Focus navigation
extension OnboardingListTests {

	@Test func focus_buildsAncestorPathAndRestoresTheDocumentWithoutChangingContent() {
		// Arrange
		let unrelated = item("unrelated", state: .expanded)
		let unrelatedChild = item("unrelated-child", level: 1)
		let parent = item("parent", state: .expanded)
		let child = item("child", level: 1, state: .expanded)
		let grandchild = item("grandchild", level: 2)
		let initial = [unrelated, unrelatedChild, parent, child, grandchild]
		var sut = OnboardingList(items: initial)

		// Act
		sut.select(ids: [child.id])
		sut.focus(on: child.id)
		let focused = sut
		sut.focus(on: nil)

		// Assert
		#expect(focused.focusPath.map(\.id) == [parent.id, child.id])
		#expect(focused.visibleItems.map(\.id) == [grandchild.id])
		#expect(focused.visibleItems.first?.level == 0)
		#expect(focused.items == initial)
		#expect(sut.focusedID == nil)
		#expect(sut.focusPath.isEmpty)
		#expect(sut.visibleItems == initial)
	}

	@Test func focus_keepsThePathWhenTheItemHasNoDescendants() {
		// Arrange
		let parent = item("parent", state: .expanded)
		let child = item("child", level: 1)
		var sut = OnboardingList(items: [parent, child])

		// Act
		sut.focus(on: child.id)

		// Assert
		#expect(sut.visibleItems.isEmpty)
		#expect(sut.focusPath.map(\.id) == [parent.id, child.id])
	}
}

// MARK: - Mirrors and value semantics
extension OnboardingListTests {

	@Test func mirror_copiesContentAndUsesItsOwnIdentityAndDestinationLevel() throws {
		// Arrange
		let source = OnboardingItemBuilder(title: .init(value: "Shared", showsCaret: true))
			.icon(.init(name: .squareStack, token: .red))
			.state(.expanded)
			.selected()
			.trailingDisclosure()
			.build(id: "source")
		let destination = item("destination", level: 2, state: .collapsed)
		var sut = OnboardingList(items: [source, destination])

		// Act
		sut.insertMirror(of: source.id, id: "mirror", under: destination.id)
		let mirror = try #require(sut.item(id: "mirror"))

		// Assert
		#expect(sut.items.map(\.id) == [source.id, destination.id, mirror.id])
		#expect(mirror.title == source.title)
		#expect(mirror.icon == .init(name: .linkPoint, token: .red))
		#expect(mirror.level == destination.level + 1)
		#expect(mirror.state == .leaf)
		#expect(mirror.isSelected)
		#expect(!mirror.showsTrailingDisclosure)
		#expect(sut.item(id: source.id) == source)
		#expect(sut.item(id: destination.id)?.state == .expanded)
	}

	@Test func copiedList_keepsIndependentItemsDuringEditsAndInsertion() {
		// Arrange
		let parent = item("parent")
		let child = item("child")
		let original = OnboardingList(items: [parent])
		var copy = original

		// Act
		copy.setTitle("Changed", for: [parent.id])
		copy.insert(child, under: parent.id)

		// Assert
		#expect(original.items == [parent])
		#expect(copy.items.map(\.id) == [parent.id, child.id])
		#expect(copy.item(id: parent.id)?.title.value == "Changed")
	}
}

#if os(macOS)
// MARK: - Identity validation
extension OnboardingListTests {

	@Test func duplicateIdentifiers_areRejectedOnInitializationAndInsertion() async {
		// Arrange
		let expectedMessage = "Duplicate onboarding item IDs"

		// Act
		let initialization = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
			await MainActor.run {
				let item = OnboardingItem(id: "same", title: .init(value: "Title"))
				_ = OnboardingList(items: [item, item])
			}
		}
		let insertion = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
			await MainActor.run {
				let item = OnboardingItem(id: "same", title: .init(value: "Title"))
				var list = OnboardingList(items: [item])
				list.insert([item], after: item.id)
			}
		}

		// Assert
		let initializationDiagnostic = String(decoding: initialization?.standardErrorContent ?? [], as: UTF8.self)
		let insertionDiagnostic = String(decoding: insertion?.standardErrorContent ?? [], as: UTF8.self)
		#expect(initializationDiagnostic.contains(expectedMessage))
		#expect(insertionDiagnostic.contains(expectedMessage))
	}
}
#endif

// MARK: - Nested data structs
private extension OnboardingListTests {

	func item(
		_ id: String,
		level: Int = 0,
		selected: Bool = false,
		state: OnboardingItem.HierarchyState = .leaf
	) -> OnboardingItem {
		OnboardingItemBuilder(title: "Same title")
			.level(level)
			.selected(selected)
			.state(state)
			.build(id: id)
	}
}
