import AppKit
import UniformTypeIdentifiers
import XCTest

final class PromoScreenshotTests: XCTestCase {

	var app: AppPage!
	private let documentWindowSize = CGSize(width: 580, height: 580)
	private var previousAppearance: XCUIDevice.Appearance?
	private var fixtureDirectory: URL?

	override func setUpWithError() throws {
		continueAfterFailure = false
		app = AppPage(app: XCUIApplication())
	}

	override func tearDownWithError() throws {
		continueAfterFailure = true
		if let previousAppearance {
			XCUIDevice.shared.appearance = previousAppearance
			self.previousAppearance = nil
		}
		if let app, app.app.state != .notRunning {
			let cancel = app.app.buttons.matching(NSPredicate(format: "identifier IN %@", ["color-picker-cancel", "icon-picker-cancel"])).firstMatch
			if cancel.exists {
				cancel.click()
			}
		}
		if let app, app.app.state != .notRunning {
			// If opening failed while the location dialog was active, dismiss it with Escape first.
			let panel = app.windows()["open-panel"]
			if panel.exists, panel.sheets.firstMatch.exists {
				app.app.typeKey(.escape, modifierFlags: [])
			}
			app.closeAll()
			if app.app.state != .notRunning {
				app.press("q", modifierFlags: .command)
				if !app.app.wait(for: .notRunning, timeout: 5) {
					app.app.terminate()
				}
			}
		}
		app = nil
		if let fixtureDirectory {
			try FileManager.default.removeItem(at: fixtureDirectory)
			self.fixtureDirectory = nil
		}
	}
}

// MARK: - Screenshots
extension PromoScreenshotTests {

	@MainActor
	func test_capturePlanLight() throws {
		try capturePlan(appearance: .light, name: "Plan-light")
	}

	@MainActor
	func test_capturePlanDark() throws {
		try capturePlan(appearance: .dark, name: "Plan-dark")
	}

	@MainActor
	func test_captureColorPickerDark() throws {
		try capturePicker(menuItem: "color", cancelIdentifier: "color-picker-cancel", name: "ColorPicker-dark")
	}

	@MainActor
	func test_captureIconPickerDark() throws {
		try capturePicker(menuItem: "icon", cancelIdentifier: "icon-picker-cancel", name: "IconPicker-dark")
	}

	@MainActor
	func test_captureFocusDark() throws {
		// Arrange
		let window = try preparePlan(appearance: .dark, fixture: "Plan-Focus")
		let document = DocumentPage(window: window)
		document.invokeContextMenu(forItemWithTitle: "Home & Health", andClick: "focus")
		XCTAssertTrue(document.waitForContextMenuToDismiss())
		document.invokeContextMenu(forItemWithTitle: "Quick cleaning", andClick: "focus")
		XCTAssertTrue(document.waitForContextMenuToDismiss())
		let path = window.descendants(matching: .any)["path-control"].firstMatch
		XCTAssertTrue(path.waitForExistence(timeout: 5), "Focus path is missing")
		let fields = window.outlines.firstMatch.textFields
		for title in ["Take out trash", "Kitchen", "Wipe countertops", "Wash dishes", "Living room", "Dust surfaces", "Vacuum floor", "Put away laundry"] {
			let item = fields.matching(NSPredicate(format: "value == %@", title)).firstMatch
			XCTAssertTrue(item.waitForExistence(timeout: 5), "Missing focused item: \(title)")
		}
		let unrelatedItem = fields.matching(NSPredicate(format: "value == %@", "Drink 1.5L water")).firstMatch
		XCTAssertTrue(unrelatedItem.waitForNonExistence(timeout: 5), "Unrelated items remain visible")
		XCTAssertEqual(window.frame.size, documentWindowSize)

		// Act
		let png = try app.captureWindow(window)

		// Assert
		try attachScreenshot(png, name: "Focus-dark", appearance: .dark)
	}
}

// MARK: - Helpers
private extension PromoScreenshotTests {

	@MainActor
	func capturePlan(appearance: XCUIDevice.Appearance, name: String) throws {
		// Arrange
		let window = try preparePlan(appearance: appearance)

		// Act
		let png = try app.captureWindow(window)

		// Assert
		try attachScreenshot(png, name: name, appearance: appearance)
	}

	@MainActor
	func capturePicker(menuItem: String, cancelIdentifier: String, name: String) throws {
		// Arrange
		let window = try preparePlan(appearance: .dark)
		let document = DocumentPage(window: window)
		document.invokeContextMenu(for: 0, andClick: menuItem)
		let sheet = window.sheets.firstMatch
		XCTAssertTrue(sheet.waitForExistence(timeout: 5), "Picker sheet did not open")
		let cancel = app.app.buttons[cancelIdentifier].firstMatch
		XCTAssertTrue(cancel.waitForExistence(timeout: 5), "Picker cancel button is missing")
		XCTAssertEqual(window.frame.size, documentWindowSize)

		// Act
		let png = try app.captureWindow(window)

		// Assert
		try attachScreenshot(png, name: name, appearance: .dark)
		cancel.click()
		XCTAssertTrue(sheet.waitForNonExistence(timeout: 5))
	}

	@MainActor
	func preparePlan(appearance: XCUIDevice.Appearance, fixture: String = "Plan") throws -> XCUIElement {
		previousAppearance = XCUIDevice.shared.appearance
		XCUIDevice.shared.appearance = appearance
		XCTAssertEqual(XCUIDevice.shared.appearance, appearance)
		let url = try makePlanCopy(fixture: fixture)
		app.launch(with: [
			"onboarding_version": "999.0.0",
			"document_window_width": String(Int(documentWindowSize.width)),
			"document_window_height": String(Int(documentWindowSize.height))
		])
		app.closeAll()
		XCTAssertTrue(app.waitUntilNoWindows(), "Unexpected windows before opening fixture")
		app.openDoc(at: url)
		XCTAssertEqual(app.windows().count, 1)
		let window = app.firstWindow()
		let title = window.title
		XCTAssertTrue(["Plan", "Plan.nlist"].contains(title), "Unexpected document title: \(title)")
		let locked = window.descendants(matching: .any).matching(NSPredicate(format: "label == %@ OR value == %@", "Locked", "Locked")).firstMatch
		XCTAssertFalse(locked.exists, "The copied document opened as Locked: \(url.path)")
		let document = DocumentPage(window: window)
		document.collapseItem(withTitle: "Self-care")
		document.collapseItem(withTitle: "Home & Health")
		for heading in ["Morning Rituals", "Evening Routine", "Home & Health", "Work/Study"] {
			let item = window.outlines.firstMatch.textFields.matching(NSPredicate(format: "value == %@", heading)).firstMatch
			XCTAssertTrue(item.waitForExistence(timeout: 5), "Missing heading: \(heading)")
		}
		XCTAssertEqual(window.frame.size, documentWindowSize)
		return window
	}

	@MainActor
	func attachScreenshot(_ png: Data, name: String, appearance: XCUIDevice.Appearance) throws {
		let attachment = XCTAttachment(data: png, uniformTypeIdentifier: UTType.png.identifier)
		attachment.name = name
		attachment.lifetime = .keepAlways
		add(attachment)

		XCTAssertEqual(XCUIDevice.shared.appearance, appearance)
		let image = try XCTUnwrap(NSBitmapImageRep(data: png))
		XCTAssertGreaterThan(image.pixelsWide, Int(documentWindowSize.width), "Capture must include the window and its shadow at native resolution")
		XCTAssertGreaterThan(image.pixelsHigh, Int(documentWindowSize.height), "Capture must include the window and its shadow at native resolution")
		XCTAssertTrue(image.hasAlpha)
		let corner = try XCTUnwrap(image.colorAt(x: 0, y: 0))
		XCTAssertEqual(corner.alphaComponent, 0)
		let middleY = image.pixelsHigh / 2
		let alphaValues = (0..<image.pixelsWide / 2).compactMap { image.colorAt(x: $0, y: middleY)?.alphaComponent }
		let shadowPixels = alphaValues.prefix(while: { $0 < 1 }).filter { $0 > 0 }
		XCTAssertGreaterThan(shadowPixels.count, 2, "The window screenshot must include a semitransparent shadow.")
	}

	func makePlanCopy(fixture: String) throws -> URL {
		let bundle = Bundle(for: Self.self)
		let source = try XCTUnwrap(bundle.url(forResource: fixture, withExtension: "nlist")
			?? bundle.url(forResource: fixture, withExtension: "nlist", subdirectory: "Fixtures"))
		let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
		try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
		fixtureDirectory = directory
		let destination = directory.appendingPathComponent("Plan.nlist")
		try FileManager.default.copyItem(at: source, to: destination)
		try FileManager.default.setAttributes([.posixPermissions: 0o600, .immutable: false], ofItemAtPath: destination.path)
		XCTAssertTrue(FileManager.default.isWritableFile(atPath: destination.path), "Fixture copy is not writable: \(destination.path)")
		return destination
	}
}
