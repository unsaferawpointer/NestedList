//
//  DocumentPage.swift
//  iOSUITests
//
//  Created by Anton Cherkasov on 03.02.2025.
//

import XCTest

@MainActor
final class DocumentPage {

	private let window: XCUIElement
	private let timeout: TimeInterval = 5

	// MARK: - Initialization

	init(window: XCUIElement) {
		self.window = window
	}
}

// MARK: - Public interface
extension DocumentPage {

	func createDocument(file: StaticString = #filePath, line: UInt = #line) {
		let button = window.buttons["Create Document"]
		guard require(button, "Create Document button", file: file, line: line) else { return }
		button.tap()
	}

	func tapAddButton(file: StaticString = #filePath, line: UInt = #line) {
		let button = window.toolbars.buttons["new-item"].firstMatch
		guard require(button, "New Item toolbar button", file: file, line: line) else { return }
		button.tap()
		// The toolbar button and its menu action share the identifier "new-item".
		tap(menuItem: "New Item…", file: file, line: line)
	}

	func contextMenu(for row: Int, file: StaticString = #filePath, line: UInt = #line) {
		guard let cell = cell(for: row, file: file, line: line) else { return }
		cell.press(forDuration: 0.5)
	}

	func tap(menuItem identifier: String, file: StaticString = #filePath, line: UInt = #line) {
		let button = window.buttons[identifier].firstMatch
		guard require(button, "Menu item \(identifier)", file: file, line: line) else { return }
		button.tap()
	}

	func text(for row: Int, file: StaticString = #filePath, line: UInt = #line) -> String? {
		guard let cell = cell(for: row, file: file, line: line) else { return nil }
		let title = cell.staticTexts["item-title"]
		guard require(title, "Title of row \(row)", file: file, line: line) else { return nil }
		return title.label
	}

	func detail(for row: Int, file: StaticString = #filePath, line: UInt = #line) -> String? {
		guard let cell = cell(for: row, file: file, line: line) else { return nil }
		let note = cell.staticTexts["item-note"]
		return note.exists ? note.label : nil
	}
}

// MARK: - Helpers
private extension DocumentPage {

	func cell(for row: Int, file: StaticString, line: UInt) -> XCUIElement? {
		guard row >= 0 else {
			XCTFail("Invalid row index: \(row)", file: file, line: line)
			return nil
		}
		let table = window.tables.firstMatch
		guard require(table, "Document table", file: file, line: line) else { return nil }
		let cell = table.cells.element(boundBy: row)
		return require(cell, "Row \(row)", file: file, line: line) ? cell : nil
	}

	func require(_ element: XCUIElement, _ name: String, file: StaticString, line: UInt) -> Bool {
		let exists = element.exists || element.waitForExistence(timeout: timeout)
		XCTAssertTrue(exists, "\(name) is missing", file: file, line: line)
		return exists
	}
}
