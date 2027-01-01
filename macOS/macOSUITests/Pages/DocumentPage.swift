//
//  DocumentPage.swift
//  macOSUITests
//
//  Created by Anton Cherkasov on 13.04.2025.
//

import XCTest

final class DocumentPage {

	static let resizeTolerance: CGFloat = 8

	private let window: XCUIElement
	private let timeout: TimeInterval = 5

	init(window: XCUIElement) {
		self.window = window
	}
}

// MARK: - Public interface
extension DocumentPage {

	func checkTitle(_ title: String) -> Bool {
		guard window.exists || window.waitForExistence(timeout: timeout) else { return false }
		return window.title == title || window.wait(for: \.title, toEqual: title, timeout: timeout)
	}

	func newItem(in targetRow: Int?, file: StaticString = #filePath, line: UInt = #line) {
		newItems(count: 1, in: targetRow, file: file, line: line)
	}

	func newItems(count: Int, in targetRow: Int?, file: StaticString = #filePath, line: UInt = #line) {
		guard count >= 0 else {
			return XCTFail("Invalid item count: \(count)", file: file, line: line)
		}
		guard count > 0 else { return }
		if let targetRow, !selectRow(targetRow, file: file, line: line) {
			return
		}
		let button = window.toolbars.menuButtons["New Item"]
		for _ in 0..<count {
			guard require(button, "New Item toolbar button", file: file, line: line) else { return }
			button.click()
			let item = window.menuItems["new-item"]
			guard require(item, "New Item menu action", file: file, line: line) else { return }
			item.click()
		}
	}

	var rowsCount: Int {
		rows.count
	}

	func waitForRowsCount(_ count: Int) -> Bool {
		if rowsCount == count { return true }
		let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "count == %d", count), object: rows)
		return XCTWaiter.wait(for: [expectation], timeout: timeout) == .completed
	}

	@discardableResult
	func selectRow(_ index: Int, file: StaticString = #filePath, line: UInt = #line) -> Bool {
		guard let row = row(for: index, file: file, line: line) else { return false }
		let cell = row.cells.firstMatch
		guard require(cell, "Cell of row \(index)", file: file, line: line) else { return false }
		cell.click()
		let selected = (row.exists && row.isSelected) || row.wait(for: \.isSelected, toEqual: true, timeout: timeout)
		XCTAssertTrue(selected, "Row \(index) was not selected", file: file, line: line)
		return selected
	}

	@discardableResult
	func rightClick(_ index: Int?, file: StaticString = #filePath, line: UInt = #line) -> Bool {
		if let index {
			guard let row = row(for: index, file: file, line: line) else { return false }
			return rightClick(row: row, file: file, line: line)
		} else {
			let placeholder = window.groups["document-placeholder"]
			guard require(placeholder, "Document placeholder", file: file, line: line) else { return false }
			placeholder.rightClick()
		}
		return require(contextMenu, "Document context menu", file: file, line: line)
	}

	func dragRow(at index: Int, toRow targetIndex: Int, file: StaticString = #filePath, line: UInt = #line) {
		guard let source = row(for: index, file: file, line: line),
			  let target = row(for: targetIndex, file: file, line: line) else { return }
		let draggedRow = source.textFields.firstMatch
		let targetRow = target.textFields.firstMatch
		guard require(draggedRow, "Text field of row \(index)", file: file, line: line),
			  require(targetRow, "Text field of row \(targetIndex)", file: file, line: line) else { return }
		draggedRow.press(forDuration: 1, thenDragTo: targetRow)
	}

	func disclosedChildRowsCount(for index: Int, file: StaticString = #filePath, line: UInt = #line) -> Int {
		guard let row = row(for: index, file: file, line: line) else { return 0 }
		return row.disclosedChildRows.count
	}

	@discardableResult
	func collapseItem(withTitle title: String, file: StaticString = #filePath, line: UInt = #line) -> Bool {
		guard let row = row(withTitle: title, file: file, line: line) else { return false }
		let disclosure = row.disclosureTriangles.firstMatch
		guard require(disclosure, "Disclosure triangle of \(title)", file: file, line: line) else { return false }

		let predicate = NSPredicate { _, _ in
			disclosure.exists && String(describing: disclosure.value ?? "") == "0"
		}
		if predicate.evaluate(with: nil) { return true }

		disclosure.click()
		let expectation = XCTNSPredicateExpectation(predicate: predicate, object: nil)
		let collapsed = XCTWaiter.wait(for: [expectation], timeout: timeout) == .completed
		XCTAssertTrue(collapsed, "Item \(title) did not collapse", file: file, line: line)
		return collapsed
	}

	func isPlaceholder() -> Bool {
		let placeholder = window.groups["document-placeholder"]
		return placeholder.exists || placeholder.waitForExistence(timeout: timeout)
	}
}

// MARK: - Window and save panel
extension DocumentPage {

	@discardableResult
	func resize(to size: CGSize, file: StaticString = #filePath, line: UInt = #line) -> Bool {
		guard size.width.isFinite, size.height.isFinite, size.width > 0, size.height > 0 else {
			XCTFail("Invalid window size: \(size)", file: file, line: line)
			return false
		}
		guard require(window, "Document window", file: file, line: line) else { return false }

		let currentSize = window.frame.size
		let delta = CGVector(dx: size.width - currentSize.width, dy: size.height - currentSize.height)
		let tolerance = Self.resizeTolerance
		if abs(delta.dx) <= tolerance, abs(delta.dy) <= tolerance { return true }

		let corner = window.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 1))
			.withOffset(CGVector(dx: -5, dy: -5))
		let destination = corner.withOffset(delta)
		corner.click(forDuration: 0.1, thenDragTo: destination)

		if waitForWindowFrame(matching: { frame in
			let actualSize = frame.size
			return abs(actualSize.width - size.width) <= tolerance && abs(actualSize.height - size.height) <= tolerance
		}) { return true }

		let actual = window.exists ? "\(window.frame.size)" : "window is missing"
		XCTFail("Expected window size \(size) (±\(tolerance) points), actual: \(actual)", file: file, line: line)
		return false
	}

	/// Moves the top-left corner of the window to the given screen coordinates.
	@discardableResult
	func move(to origin: CGPoint, file: StaticString = #filePath, line: UInt = #line) -> Bool {
		guard origin.x.isFinite, origin.y.isFinite else {
			XCTFail("Invalid window origin: \(origin)", file: file, line: line)
			return false
		}
		guard require(window, "Document window", file: file, line: line) else { return false }

		let initialFrame = window.frame
		let delta = CGVector(dx: origin.x - initialFrame.minX, dy: origin.y - initialFrame.minY)
		let tolerance: CGFloat = 2
		if abs(delta.dx) <= tolerance, abs(delta.dy) <= tolerance { return true }

		let titleBar = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0))
			.withOffset(CGVector(dx: 0, dy: 12))
		let destination = titleBar.withOffset(delta)
		titleBar.click(forDuration: 0.1, thenDragTo: destination)

		if waitForWindowFrame(matching: { frame in
			abs(frame.minX - origin.x) <= tolerance && abs(frame.minY - origin.y) <= tolerance
				&& abs(frame.width - initialFrame.width) <= tolerance && abs(frame.height - initialFrame.height) <= tolerance
		}) { return true }

		let actual = window.exists ? "\(window.frame)" : "window is missing"
		XCTFail("Expected window origin \(origin) and size \(initialFrame.size), actual: \(actual)", file: file, line: line)
		return false
	}

	@discardableResult
	func close(file: StaticString = #filePath, line: UInt = #line) -> Bool {
		guard window.exists else { return true }
		if contextMenu.exists {
			window.typeKey(.escape, modifierFlags: [])
		}
		let discardButton = window.buttons["DontSaveButton"].firstMatch
		if !discardButton.exists {
			if savePanel != nil {
				guard clickSavePanelCancelButton(file: file, line: line) else { return false }
			}
			let button = window.buttons[XCUIIdentifierCloseWindow]
			guard (button.exists && button.isHittable) || button.wait(for: \.isHittable, toEqual: true, timeout: timeout) else {
				XCTFail("Close window button is not available", file: file, line: line)
				return false
			}
			button.click()
		}

		if window.exists && !discardButton.exists {
			let expectation = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
				!self.window.exists || discardButton.exists
			}, object: nil)
			guard XCTWaiter.wait(for: [expectation], timeout: timeout) == .completed else {
				XCTFail("Window did not close or show a discard confirmation", file: file, line: line)
				return false
			}
		}
		if discardButton.exists {
			discardButton.click()
		}
		let closed = !window.exists || window.waitForNonExistence(timeout: timeout)
		XCTAssertTrue(closed, "Document window did not close", file: file, line: line)
		return closed
	}

	func savePanelExists() -> Bool {
		if savePanel != nil { return true }
		let expectation = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
			self.savePanel != nil
		}, object: nil)
		return XCTWaiter.wait(for: [expectation], timeout: timeout) == .completed
	}

	@discardableResult
	func clickSavePanelCancelButton(file: StaticString = #filePath, line: UInt = #line) -> Bool {
		guard savePanelExists(), let panel = savePanel else {
			XCTFail("Save panel is missing", file: file, line: line)
			return false
		}
		let cancelButton = panel.buttons["CancelButton"].firstMatch
		guard require(cancelButton, "Save panel Cancel button", file: file, line: line) else { return false }
		cancelButton.click()
		let dismissed = !panel.exists || panel.waitForNonExistence(timeout: timeout)
		XCTAssertTrue(dismissed, "Save panel did not close", file: file, line: line)
		return dismissed
	}
}

// MARK: - Context menu support
extension DocumentPage {

	func invokeContextMenu(for index: Int, andClick item: String, file: StaticString = #filePath, line: UInt = #line) {
		guard rightClick(index, file: file, line: line) else { return }
		clickContextMenuItem(item, file: file, line: line)
	}

	func invokeContextMenu(forItemWithTitle title: String, andClick item: String, file: StaticString = #filePath, line: UInt = #line) {
		guard let row = row(withTitle: title, file: file, line: line),
			  rightClick(row: row, file: file, line: line) else { return }
		clickContextMenuItem(item, file: file, line: line)
	}

	func checkMenuItem(with id: String, title: String, isEnabled: Bool, file: StaticString = #filePath, line: UInt = #line) {
		guard require(contextMenu, "Document context menu", file: file, line: line) else { return }
		let element = contextMenu.menuItems[id]
		guard require(element, "Context menu item \(id)", file: file, line: line) else { return }
		XCTAssertEqual(element.isEnabled, isEnabled, file: file, line: line)
		XCTAssertEqual(element.title, title, file: file, line: line)
	}

	func waitForContextMenuToDismiss() -> Bool {
		let menu = contextMenu
		return !menu.exists || menu.waitForNonExistence(timeout: timeout)
	}
}

// MARK: - Helpers
private extension DocumentPage {

	func waitForWindowFrame(matching condition: @escaping (CGRect) -> Bool) -> Bool {
		let predicate = NSPredicate { _, _ in
			self.window.exists && condition(self.window.frame)
		}
		if predicate.evaluate(with: nil) { return true }
		let expectation = XCTNSPredicateExpectation(predicate: predicate, object: nil)
		return XCTWaiter.wait(for: [expectation], timeout: timeout) == .completed
	}

	var outline: XCUIElement {
		window.outlines.firstMatch
	}

	var rows: XCUIElementQuery {
		outline.children(matching: .outlineRow)
	}

	var contextMenu: XCUIElement {
		window.menus["context-menu"].firstMatch
	}

	var savePanel: XCUIElement? {
		let sheet = window.sheets.firstMatch
		if sheet.exists { return sheet }
		let dialog = window.dialogs.firstMatch
		return dialog.exists ? dialog : nil
	}

	func row(for index: Int, file: StaticString, line: UInt) -> XCUIElement? {
		guard index >= 0 else {
			XCTFail("Invalid row index: \(index)", file: file, line: line)
			return nil
		}
		let row = rows.element(boundBy: index)
		return require(row, "Row \(index)", file: file, line: line) ? row : nil
	}

	func row(withTitle title: String, file: StaticString, line: UInt) -> XCUIElement? {
		let row = rows.containing(NSPredicate(format: "value == %@", title)).firstMatch
		return require(row, "Row titled \(title)", file: file, line: line) ? row : nil
	}

	func rightClick(row: XCUIElement, file: StaticString, line: UInt) -> Bool {
		let cell = row.cells.firstMatch
		guard require(cell, "Cell of document row", file: file, line: line) else { return false }
		cell.rightClick()
		return require(contextMenu, "Document context menu", file: file, line: line)
	}

	func clickContextMenuItem(_ item: String, file: StaticString, line: UInt) {
		let element = contextMenu.menuItems[item]
		guard require(element, "Context menu item \(item)", file: file, line: line) else { return }
		element.click()
	}

	func require(_ element: XCUIElement, _ name: String, file: StaticString, line: UInt) -> Bool {
		let exists = element.exists || element.waitForExistence(timeout: timeout)
		XCTAssertTrue(exists, "\(name) is missing", file: file, line: line)
		return exists
	}
}
