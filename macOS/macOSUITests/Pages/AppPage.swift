//
//  AppPage.swift
//  macOSUITests
//
//  Created by Anton Cherkasov on 13.04.2025.
//

import XCTest
import Foundation
import Carbon

final class AppPage {

	var app: XCUIApplication

	init(app: XCUIApplication) {
		self.app = app
	}
}

// MARK: - Public Interface
extension AppPage {

	func launch(with defaults: [String: String] = [:]) {
		app.launchArguments.append("--UITesting")
		for (key, value) in defaults {
			app.launchEnvironment[key] = value
		}
		app.launch()
		app.activate()
	}

	func newDoc(file: StaticString = #filePath, line: UInt = #line) {
		let expectedCount = app.windows.count + 1
		guard selectMenuItem("new-document", in: "file-menu") else {
			return XCTFail("File > New menu item is missing", file: file, line: line)
		}
		XCTAssertTrue(waitForWindowsCount(atLeast: expectedCount), "New document window did not open", file: file, line: line)
	}

	func openDoc() {
		if !selectMenuItem("open-document", in: "file-menu") {
			press("o", modifierFlags: .command)
		}
	}

	func saveDoc() {
		if !selectMenuItem("save-document", in: "file-menu") {
			press("s", modifierFlags: .command)
		}
	}

	func saveAsDoc(file: StaticString = #filePath, line: UInt = #line) {
		press("s", modifierFlags: [.command, .option, .shift], file: file, line: line)
	}

	func closeDoc() {
		if !selectMenuItem("close-document", in: "file-menu") {
			press("w", modifierFlags: .command)
		}
	}

	func newItem(file: StaticString = #filePath, line: UInt = #line) {
		XCTAssertTrue(selectMenuItem("new-item", in: "editor-menu"), "Editor > New Item menu item is missing", file: file, line: line)
	}

	func onboarding() -> XCUIElement {
		return app.dialogs["onboarding-window"].firstMatch
	}

	func firstWindow() -> XCUIElement {
		return app.windows.firstMatch
	}

	func windows() -> XCUIElementQuery {
		return app.windows
	}

	func closeAll(file: StaticString = #filePath, line: UInt = #line) {
		guard app.state != .notRunning else { return }
		var count = app.windows.count
		if count > 0, app.state != .runningForeground {
			app.activate()
		}
		while count > 0 {
			let openPanel = app.windows["open-panel"]
			if openPanel.exists {
				let button = openPanel.buttons["CancelButton"]
				guard button.exists || button.waitForExistence(timeout: 5) else {
					return XCTFail("Open panel Cancel button is missing", file: file, line: line)
				}
				button.click()
			} else {
				guard let window = app.windows.allElementsBoundByAccessibilityElement.first else {
					return XCTFail("Document window is missing during cleanup", file: file, line: line)
				}
				guard DocumentPage(window: window).close(file: file, line: line) else { return }
			}
			if app.windows.count >= count {
				let expectation = XCTNSPredicateExpectation(predicate: NSPredicate(format: "count < %d", count), object: app.windows)
				guard XCTWaiter.wait(for: [expectation], timeout: 5) == .completed else {
					return XCTFail("Window count did not decrease during cleanup", file: file, line: line)
				}
			}
			count = app.windows.count
		}
	}

	func press(_ key: String, modifierFlags: XCUIElement.KeyModifierFlags, file: StaticString = #filePath, line: UInt = #line) {
		if app.state != .runningForeground {
			app.activate()
		}
		guard app.state == .runningForeground || app.wait(for: .runningForeground, timeout: 5) else {
			return XCTFail("Application is not in the foreground", file: file, line: line)
		}
		guard let previousSource = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue(),
			  let asciiSource = TISCopyCurrentASCIICapableKeyboardInputSource()?.takeRetainedValue() else {
			return XCTFail("Keyboard input source is unavailable", file: file, line: line)
		}
		let needsSwitch = !CFEqual(previousSource, asciiSource)
		if needsSwitch {
			guard TISSelectInputSource(asciiSource) == noErr else {
				return XCTFail("Could not select an ASCII keyboard input source", file: file, line: line)
			}
		}
		defer {
			if needsSwitch {
				XCTAssertEqual(TISSelectInputSource(previousSource), noErr, "Could not restore the keyboard input source", file: file, line: line)
			}
		}
		let predicate = NSPredicate { _, _ in
			guard let current = TISCopyCurrentKeyboardInputSource()?.takeRetainedValue() else { return false }
			return CFEqual(current, asciiSource)
		}
		if !predicate.evaluate(with: nil) {
			let expectation = XCTNSPredicateExpectation(predicate: predicate, object: nil)
			guard XCTWaiter.wait(for: [expectation], timeout: 5) == .completed else {
				return XCTFail("ASCII keyboard input source did not become active", file: file, line: line)
			}
		}
		let originalID = inputSourceIdentifier(previousSource)
		let activeID = inputSourceIdentifier(asciiSource)
		XCTContext.runActivity(named: "Press \(key) using \(activeID), initial input source \(originalID)") { _ in
			app.typeKey(key, modifierFlags: modifierFlags)
		}
	}

	func waitUntilNoWindows() -> Bool {
		if app.windows.count == 0 { return true }
		let predicate = NSPredicate(format: "count == 0")
		let expectation = XCTNSPredicateExpectation(predicate: predicate, object: app.windows)
		return XCTWaiter.wait(for: [expectation], timeout: 5) == .completed
	}

	func waitForWindowsCount(atLeast count: Int) -> Bool {
		if app.windows.count >= count { return true }
		let predicate = NSPredicate(format: "count >= %d", count)
		let expectation = XCTNSPredicateExpectation(predicate: predicate, object: app.windows)
		return XCTWaiter.wait(for: [expectation], timeout: 5) == .completed
	}
}

// MARK: - Private helpers
private extension AppPage {

	func inputSourceIdentifier(_ source: TISInputSource) -> String {
		guard let property = TISGetInputSourceProperty(source, kTISPropertyInputSourceID) else { return "Unknown" }
		return Unmanaged<CFString>.fromOpaque(property).takeUnretainedValue() as String
	}

	func selectMenuItem(_ identifier: String, in menu: String) -> Bool {
		let menuBarItem = app.menuBars.menuBarItems[menu]
		guard menuBarItem.exists || menuBarItem.waitForExistence(timeout: 5) else {
			return false
		}
		menuBarItem.click()
		let menuItem = menuBarItem.menuItems[identifier]
		guard menuItem.exists || menuItem.waitForExistence(timeout: 5), menuItem.isEnabled else {
			return false
		}
		menuItem.click()
		return true
	}
}
