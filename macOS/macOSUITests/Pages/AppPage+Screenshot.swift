import AppKit
import XCTest

// MARK: - Screenshots
extension AppPage {

	/// Captures the frontmost standard window using macOS's native window screenshot mode.
	/// The PNG includes the system shadow and transparent margins at the original pixel resolution.
	@MainActor
	func captureActiveWindow() throws -> Data {
		try captureWindow(matchingFrame: nil)
	}

	/// Captures a specific window and any attached sheets, including their system framing effects.
	@MainActor
	func captureWindow(_ window: XCUIElement) throws -> Data {
		try captureWindow(matchingFrame: window.frame)
	}
}

// MARK: - Helpers
private extension AppPage {

	@MainActor
	func captureWindow(matchingFrame frame: CGRect?) throws -> Data {
		guard app.state == .runningForeground,
			  let application = NSWorkspace.shared.frontmostApplication,
			  application.bundleIdentifier == "dev.zeroindex.NestedList" else {
			throw WindowScreenshotError.applicationNotActive
		}

		// WindowServer returns visible windows in front-to-back order.
		let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly, .excludeDesktopElements], kCGNullWindowID) as? [[String: Any]] ?? []
		guard let window = windows.first(where: {
			guard $0[kCGWindowOwnerPID as String] as? pid_t == application.processIdentifier,
				  $0[kCGWindowLayer as String] as? Int == 0 else { return false }
			guard let frame else { return true }
			guard let bounds = $0[kCGWindowBounds as String] as? [String: Any],
				  let rectangle = CGRect(dictionaryRepresentation: bounds as CFDictionary) else { return false }
			return abs(rectangle.minX - frame.minX) <= 2 && abs(rectangle.minY - frame.minY) <= 2
				&& abs(rectangle.width - frame.width) <= 2 && abs(rectangle.height - frame.height) <= 2
		}), let windowID = window[kCGWindowNumber as String] as? CGWindowID else {
			throw WindowScreenshotError.windowNotFound(frame)
		}

		let url = FileManager.default.temporaryDirectory
			.appendingPathComponent(UUID().uuidString)
			.appendingPathExtension("png")
		defer { try? FileManager.default.removeItem(at: url) }

		let process = Process()
		process.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
		// Native window mode includes attached sheets and the system window shadow by default.
		process.arguments = ["-x", "-l\(windowID)", "-tpng", url.path]
		let errors = Pipe()
		process.standardError = errors
		try process.run()
		let diagnostics = errors.fileHandleForReading.readDataToEndOfFile()
		process.waitUntilExit()

		guard process.terminationStatus == 0, FileManager.default.fileExists(atPath: url.path) else {
			throw WindowScreenshotError.captureFailed(String(decoding: diagnostics, as: UTF8.self))
		}
		return try Data(contentsOf: url)
	}
}

private enum WindowScreenshotError {
	case applicationNotActive
	case windowNotFound(CGRect?)
	case captureFailed(String)
}

// MARK: - LocalizedError
extension WindowScreenshotError: LocalizedError {

	var errorDescription: String? {
		switch self {
			case .applicationNotActive:
				return "Nested List must be in the foreground to capture its active window."
			case let .windowNotFound(frame):
				return frame.map { "No visible Nested List window was found at \($0)." } ?? "No visible Nested List window was found."
			case let .captureFailed(diagnostics):
				return "Window capture failed. Check Screen Recording permission for the UI test runner. \(diagnostics)"
		}
	}
}
