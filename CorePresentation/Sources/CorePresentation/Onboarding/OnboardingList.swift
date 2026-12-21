//
//  OnboardingList.swift
//  CorePresentation
//
//  Created by Anton Cherkasov on 13.12.2026.
//

import DesignSystem

/// Value state for an onboarding list. Items are read-only outside its ID-based operations.
struct OnboardingList {

	private(set) var items: [OnboardingItem]
	private(set) var focusedID: String?

	init(items: [OnboardingItem] = []) {
		precondition(Set(items.map(\.id)).count == items.count, "Duplicate onboarding item IDs")
		self.items = items
	}
}

// MARK: - Focus navigation
extension OnboardingList {

	var visibleItems: [OnboardingItem] {
		guard let focusedID else {
			return items
		}
		let rootLevel = items[index(of: focusedID)].level + 1
		return descendants(of: focusedID).map { item in
			var row = item
			row.level -= rootLevel
			return row
		}
	}

	var focusPath: [OnboardingItem] {
		guard let focusedID else {
			return []
		}
		let focusedIndex = index(of: focusedID)
		var path = [items[focusedIndex]]
		var level = items[focusedIndex].level
		for item in items[..<focusedIndex].reversed() where item.level < level {
			path.append(item)
			level = item.level
		}
		return path.reversed()
	}

	mutating func focus(on id: String?) {
		if let id {
			_ = index(of: id)
		}
		focusedID = id
		select(ids: [])
	}
}

// MARK: - Reading
extension OnboardingList {

	func item(id: String) -> OnboardingItem? {
		items.first { $0.id == id }
	}

	func descendants(of parentID: String) -> [OnboardingItem] {
		let parentIndex = index(of: parentID)
		return Array(items.dropFirst(parentIndex + 1).prefix { $0.level > items[parentIndex].level })
	}
}

// MARK: - Content and appearance
extension OnboardingList {

	mutating func setTitle(_ title: String, for ids: [String]) {
		update(ids: ids) { $0.title.value = title }
	}

	mutating func setCaretVisible(_ isVisible: Bool, for ids: [String]) {
		update(ids: ids) { $0.title.showsCaret = isVisible }
	}

	mutating func setCompleted(_ isCompleted: Bool, for ids: [String]) {
		update(ids: ids) {
			$0.title.strikethrough = isCompleted
			$0.title.colorToken = isCompleted ? .disabledText : .primary
			$0.icon.appearence = .monochrome(token: isCompleted ? .tertiary : .primary)
		}
	}

	mutating func setIcon(_ icon: SemanticImage, for id: String) {
		update(ids: [id]) { $0.icon.name = icon }
	}

	mutating func setIconColor(_ color: ColorToken, for id: String) {
		update(ids: [id]) { $0.icon.appearence = .monochrome(token: color) }
	}
}

// MARK: - Selection
extension OnboardingList {

	mutating func select(ids: [String]) {
		let identifiers = Set(ids)
		for index in items.indices {
			items[index].isSelected = identifiers.contains(items[index].id)
		}
	}
}

// MARK: - Hierarchy
extension OnboardingList {

	mutating func setExpanded(_ isExpanded: Bool, for id: String) {
		update(ids: [id]) { $0.state = isExpanded ? .expanded : .collapsed }
	}

	mutating func insert(_ item: OnboardingItem, under parentID: String) {
		let parentIndex = index(of: parentID)
		var child = item
		child.level = items[parentIndex].level + 1
		insert([child], after: parentID)
		items[parentIndex].state = .expanded
	}

	/// Restores a prepared branch without changing its levels or identities.
	mutating func insert(_ inserted: [OnboardingItem], after id: String) {
		let index = index(of: id)
		let identifiers = inserted.map(\.id)
		precondition(Set(identifiers).count == inserted.count, "Duplicate onboarding item IDs")
		precondition(Set(items.map(\.id)).isDisjoint(with: identifiers), "Duplicate onboarding item IDs")
		items.insert(contentsOf: inserted, at: index + 1)
	}

	mutating func remove(ids: [String]) {
		let identifiers = Set(ids)
		items.removeAll { identifiers.contains($0.id) }
	}
}

// MARK: - Mirrors
extension OnboardingList {

	mutating func insertMirror(of sourceID: String, id: String, under parentID: String) {
		var mirror = items[index(of: sourceID)]
		mirror.id = id
		mirror.icon.name = .linkPoint
		mirror.state = .leaf
		mirror.showsTrailingDisclosure = false
		insert(mirror, under: parentID)
	}
}

// MARK: - Equatable
extension OnboardingList: Equatable { }

// MARK: - Private methods
private extension OnboardingList {

	func index(of id: String) -> Int {
		guard let index = items.firstIndex(where: { $0.id == id }) else {
			fatalError("Missing onboarding item: \(id)")
		}
		return index
	}

	mutating func update(ids: [String], _ transform: (inout OnboardingItem) -> Void) {
		for id in Set(ids) {
			let index = index(of: id)
			transform(&items[index])
		}
	}
}
