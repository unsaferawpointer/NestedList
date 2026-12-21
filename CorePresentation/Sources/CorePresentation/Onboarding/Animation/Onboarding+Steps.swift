//
//  Onboarding+Steps.swift
//  CorePresentation
//
//  Created by Anton Cherkasov on 20.11.2026.
//

import DesignSystem
import Foundation

// MARK: - Feature steps
extension Onboarding {

	typealias T = OnboardingList

	static func makeSubitemsSteps(initial: T) -> [Step<T>] {
		guard initial.item(id: String.appUpdate) != nil else {
			assertionFailure("Missing onboarding parent")
			return []
		}
		let text = OnboardingItemsLocalization().releaseChecklistTitle
		let newItem = OnboardingItemBuilder(title: .init(value: "", showsCaret: true))
			.icon(.init(name: .asteriskPoint, token: .primary))
			.selected()
			.build(id: String.releaseChecklist)
		var expanded = initial
		expanded.insert(newItem, under: String.appUpdate)
		expanded.setTitle(text, for: [newItem.id])
		expanded.setCaretVisible(false, for: [newItem.id])
		expanded.select(ids: [])
		let children = expanded.descendants(of: String.appUpdate)

		return addingSubitem(parentID: String.appUpdate, newItem: newItem, text: text)
			+ togglingSubitems(parentID: String.appUpdate, children: children)
			+ [Step(duration: .seconds(2))]
	}

	@AnimationBuilder<T>
	static func makeCustomizationSteps() -> [Step<T>] {
		Step<T>(duration: .milliseconds(800))
		customizingItems()
		Step<T>(duration: .seconds(2))
	}

	static func makeMirrorsSteps(initial: T) -> [Step<T>] {
		guard
			initial.item(id: String.releaseChecklist) != nil,
			initial.item(id: String.today) != nil
		else {
			assertionFailure("Missing onboarding mirror source or destination")
			return []
		}
		let text = OnboardingItemsLocalization().releaseChecklistForLaunchTitle
		return [
			Step { list in
				list.setTitle("", for: [String.releaseChecklist])
				list.setCompleted(false, for: [String.releaseChecklist])
				list.setCaretVisible(true, for: [String.releaseChecklist])
				list.insertMirror(of: String.releaseChecklist, id: String.releaseChecklistMirror, under: String.today)
				list.select(ids: [String.releaseChecklist, String.releaseChecklistMirror])
			},
			Step(duration: .milliseconds(800))
		] + usingMirrors(identifiers: [String.releaseChecklist, String.releaseChecklistMirror], text: text)
	}

	@AnimationBuilder<T>
	static func makeFocusSteps() -> [Step<T>] {
		Step<T>(duration: .milliseconds(800))
		Step<T>(duration: .milliseconds(150)) { list in
			list.select(ids: [String.appUpdate])
		}
		Step<T>(duration: .milliseconds(600))
		Step<T>(duration: .milliseconds(300)) { list in
			list.focus(on: String.appUpdate)
		}
		Step<T>(duration: .seconds(2))
		Step<T>(duration: .milliseconds(150)) { list in
			list.select(ids: [String.projects])
		}
		Step<T>(duration: .milliseconds(600))
		Step<T>(duration: .milliseconds(300)) { list in
			list.focus(on: String.projects)
		}
		Step<T>(duration: .seconds(2))
	}
}

// MARK: - Private methods
private extension Onboarding {

	@AnimationBuilder<T>
	static func addingSubitem(
		parentID: String,
		newItem: OnboardingItem,
		text: String
	) -> [Step<T>] {
		Step<T>(duration: .milliseconds(800))
		Step<T>(duration: .milliseconds(250)) { list in
			list.select(ids: [])
			list.insert(newItem, under: parentID)
		}
		Step<T>(duration: .milliseconds(350))
		typing(text, into: [newItem.id])
		Step<T> { list in
			list.setCaretVisible(false, for: [newItem.id])
		}
		Step<T>(duration: .seconds(1))
	}

	@AnimationBuilder<T>
	static func togglingSubitems(
		parentID: String,
		children: [OnboardingItem]
	) -> [Step<T>] {
		Step<T>(duration: .milliseconds(250)) { list in
			list.select(ids: [parentID])
			list.setExpanded(false, for: parentID)
			list.remove(ids: children.map(\.id))
		}
		Step<T>(duration: .milliseconds(800))
		Step<T>(duration: .milliseconds(250)) { list in
			list.setExpanded(true, for: parentID)
			list.select(ids: [])
			list.insert(children, after: parentID)
		}
	}

	@AnimationBuilder<T>
	static func customizingItems() -> [Step<T>] {
		customizingRoot(id: String.projects, icon: .squareStack)
		customizingRoot(id: String.today, icon: .calendar, color: .red)
		Step<T>(duration: .milliseconds(150)) { list in
			list.select(ids: [String.releaseChecklist])
		}
		Step<T>(duration: .milliseconds(250))
		Step<T>(duration: .milliseconds(150)) { list in
			list.setCompleted(true, for: [String.releaseChecklist])
		}
		Step<T>(duration: .milliseconds(700))
		Step<T>(duration: .milliseconds(150)) { list in
			list.select(ids: [])
		}
		Step<T>(duration: .milliseconds(400))
	}

	@AnimationBuilder<T>
	static func customizingRoot(
		id: String,
		icon: SemanticImage,
		color: ColorToken? = nil
	) -> [Step<T>] {
		Step<T>(duration: .milliseconds(150)) { list in
			list.select(ids: [id])
		}
		Step<T>(duration: .milliseconds(250))
		Step<T>(duration: .milliseconds(150)) { list in
			list.setIcon(icon, for: id)
		}
		if let color {
			Step<T>(duration: .milliseconds(250))
			Step<T>(duration: .milliseconds(150)) { list in
				list.setIconColor(color, for: id)
			}
		}
		Step<T>(duration: .milliseconds(400))
		Step<T>(duration: .milliseconds(150)) { list in
			list.select(ids: [])
		}
	}

	@AnimationBuilder<T>
	static func usingMirrors(
		identifiers: [String],
		text: String
	) -> [Step<T>] {
		typing(text, into: identifiers)
		Step<T> { list in
			list.setCaretVisible(false, for: identifiers)
		}
		Step<T>(duration: .milliseconds(500))
		Step<T>(duration: .milliseconds(150)) { list in
			list.setCompleted(true, for: identifiers)
		}
		Step<T>(duration: .seconds(2))
	}

	@AnimationBuilder<T>
	static func typing(
		_ text: String,
		into identifiers: [String]
	) -> [Step<T>] {
		for endIndex in text.indices {
			let value = String(text[...endIndex])
			Step<T> { list in
				list.setTitle(value, for: identifiers)
			}
			Step<T>(duration: .milliseconds(65))
		}
	}
}
