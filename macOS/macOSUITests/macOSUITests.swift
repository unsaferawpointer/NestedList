//
//  macOSUITests.swift
//  macOSUITests
//
//  Created by Anton Cherkasov on 26.01.2025.
//

import XCTest

final class macOSUITests: XCTestCase {

	var app: AppPage!

	override func setUpWithError() throws {
		continueAfterFailure = false
		app = AppPage(app: XCUIApplication())
		app.launch(with: ["onboarding_version": "999.0.0"])
		app.closeAll()
		app.app.activate()
		_ = app.waitUntilNoWindows()
	}

	override func tearDownWithError() throws {
		continueAfterFailure = true
		app?.closeAll()
		app?.app.terminate()
		app = nil
	}
}

// MARK: - Common cases
extension macOSUITests {

	func test_createNewAnyTimes() {
		// Arrange
		let app = prepareApp()

		// Act
		for count in 1...3 {
			app.press("n", modifierFlags: .command)
			XCTAssertTrue(app.waitForWindowsCount(atLeast: count), "Document \(count) did not open")
		}

		// Assert
		XCTAssertEqual(app.windows().count, 3)
	}

	// Test - case: 1.2
	func test_createNew() {
		// Arrange
		let app = prepareApp()

		// Act
		app.press("n", modifierFlags: .command)

		let window = app.firstWindow()
		let doc = DocumentPage(window: window)
		doc.move(to: .init(x: 256, y: 35))
		doc.resize(to: .init(width: 640, height: 640))

		// Assert
		XCTAssertTrue(doc.checkTitle("Untitled"))
		XCTAssertTrue(doc.isPlaceholder())
	}

	// Test - case: 1.2
	func test_createNewFromMainMenu() {
		// Arrange
		let app = prepareApp()

		// Act
		app.newDoc()

		let window = app.firstWindow()
		let doc = DocumentPage(window: window)

		// Assert
		XCTAssertTrue(doc.checkTitle("Untitled"))
		XCTAssertTrue(doc.isPlaceholder())
	}

	func test_open() {
		// Arrange
		let app = prepareApp()

		// Act
		app.press("o", modifierFlags: .command)

		// Assert
		let panel = app.windows()["open-panel"]
		XCTAssertTrue(panel.exists || panel.waitForExistence(timeout: 5))
	}

	func test_save_whenDocumentIsNew() {
		// Arrange
		let app = prepareApp()
		app.newDoc()

		let window = app.firstWindow()
		let doc = DocumentPage(window: window)

		// Act
		app.press("s", modifierFlags: .command)

		XCTAssertTrue(doc.savePanelExists())
		doc.clickSavePanelCancelButton()
	}

	func test_saveAs() {
		// Arrange
		let app = prepareApp()
		app.newDoc()

		let window = app.firstWindow()
		let doc = DocumentPage(window: window)

		// Act
		app.saveAsDoc()

		XCTAssertTrue(doc.savePanelExists())
		doc.clickSavePanelCancelButton()
	}

	func test_close() {
		// Arrange
		let app = prepareApp()
		app.newDoc()

		// Act
		app.press("w", modifierFlags: .command)

		// Assert
		XCTAssertTrue(app.waitUntilNoWindows())
	}

	func test_resizeWindow() {
		// Arrange
		let app = prepareApp()
		app.newDoc()
		let window = app.firstWindow()
		let doc = DocumentPage(window: window)
		let initialSize = window.frame.size
		let targetSize = CGSize(width: initialSize.width + 80, height: initialSize.height + 60)

		// Act
		doc.resize(to: targetSize)

		// Assert
		let actualSize = window.frame.size
		XCTAssertEqual(actualSize.width, targetSize.width, accuracy: DocumentPage.resizeTolerance)
		XCTAssertEqual(actualSize.height, targetSize.height, accuracy: DocumentPage.resizeTolerance)
	}

	func test_moveWindow() {
		// Arrange
		let app = prepareApp()
		app.newDoc()
		let window = app.firstWindow()
		let doc = DocumentPage(window: window)
		let initialFrame = window.frame
		let targetOrigin = CGPoint(x: initialFrame.minX + 80, y: initialFrame.minY - 60)

		// Act
		doc.move(to: targetOrigin)

		// Assert
		let actualFrame = window.frame
		XCTAssertEqual(actualFrame.minX, targetOrigin.x, accuracy: 2)
		XCTAssertEqual(actualFrame.minY, targetOrigin.y, accuracy: 2)
		XCTAssertEqual(actualFrame.width, initialFrame.width, accuracy: 2)
		XCTAssertEqual(actualFrame.height, initialFrame.height, accuracy: 2)
	}
}

// MARK: - Test context menu
extension macOSUITests {

	func test_contextMenu_whenDocumentIsEmpty() {
		// Arrange
		let app = prepareApp()
		app.newDoc()

		let window = app.firstWindow()
		let doc = DocumentPage(window: window)

		// Act
		doc.rightClick(nil)

		// Assert
		doc.checkMenuItem(with: "new-item", title: "New Item", isEnabled: true)
		doc.checkMenuItem(with: "edit", title: "Edit…", isEnabled: false)
		doc.checkMenuItem(with: "completed-toggle", title: "Strikethrough", isEnabled: false)
		doc.checkMenuItem(with: "note-toggle", title: "Note", isEnabled: false)
		doc.checkMenuItem(with: "icon", title: "Icon…", isEnabled: false)
		doc.checkMenuItem(with: "delete", title: "Delete", isEnabled: false)
		doc.checkMenuItem(with: "focus", title: "Focus", isEnabled: false)
		doc.checkMenuItem(with: "open-in-new-window", title: "Open in New Window", isEnabled: false)

	}

	func test_contextMenu_whenDocumentIsNotEmpty() {
		// Arrange
		let app = prepareApp()
		app.newDoc()

		let window = app.firstWindow()
		let doc = DocumentPage(window: window)

		for count in 1...3 {
			app.newItem()
			XCTAssertTrue(doc.waitForRowsCount(count))
		}

		// Act
		doc.rightClick(0)

		// Assert
		doc.checkMenuItem(with: "new-item", title: "New Item", isEnabled: true)
		doc.checkMenuItem(with: "edit", title: "Edit…", isEnabled: true)
		doc.checkMenuItem(with: "completed-toggle", title: "Strikethrough", isEnabled: true)
		doc.checkMenuItem(with: "note-toggle", title: "Note", isEnabled: true)
		doc.checkMenuItem(with: "icon", title: "Icon…", isEnabled: true)
		doc.checkMenuItem(with: "delete", title: "Delete", isEnabled: true)
		doc.checkMenuItem(with: "focus", title: "Focus", isEnabled: true)
		doc.checkMenuItem(with: "open-in-new-window", title: "Open in New Window", isEnabled: true)
	}

	func test_contextMenu_focus() {
		// Arrange
		let app = prepareApp()
		app.newDoc()

		let window = app.firstWindow()
		let doc = DocumentPage(window: window)
		app.newItem()
		XCTAssertTrue(doc.waitForRowsCount(1))

		// Act
		doc.invokeContextMenu(for: 0, andClick: "focus")

		// Assert
		XCTAssertTrue(doc.waitForContextMenuToDismiss())
		XCTAssertTrue(doc.isPlaceholder())
		XCTAssertEqual(doc.rowsCount, 0)
	}

	func test_contextMenu_openInNewWindow() {
		// Arrange
		let app = prepareApp()
		app.newDoc()

		let window = app.firstWindow()
		let doc = DocumentPage(window: window)
		app.newItem()
		XCTAssertTrue(doc.waitForRowsCount(1))
		let expectedCount = app.windows().count + 1

		// Act
		doc.invokeContextMenu(for: 0, andClick: "open-in-new-window")

		// Assert
		XCTAssertTrue(app.waitForWindowsCount(atLeast: expectedCount))
	}
}

// MARK: - Toolbar
extension macOSUITests {

	func test_createItemsFromToolbar() {
		// Arrange
		let app = prepareApp()
		app.newDoc()
		let doc = DocumentPage(window: app.firstWindow())

		// Act
		doc.newItems(count: 2, in: nil)

		// Assert
		XCTAssertTrue(doc.waitForRowsCount(2))
	}
}

// MARK: - Keyboard shortcuts
extension macOSUITests {

	func test_createItemWithShortcut() {
		// Arrange
		let app = prepareApp()
		app.newDoc()
		let doc = DocumentPage(window: app.firstWindow())

		// Act
		app.press("t", modifierFlags: .command)

		// Assert
		XCTAssertTrue(doc.waitForRowsCount(1))
	}
}

// MARK: - Helpers
private extension macOSUITests {

	func prepareApp() -> AppPage {
		return app
	}
}
