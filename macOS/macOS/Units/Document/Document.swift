//
//  Document.swift
//  macOS
//
//  Created by Anton Cherkasov on 16.11.2024.
//

import Cocoa
import CoreModule
import CorePresentation

class Document: NSDocument {

	private let windowFrameAutosaveName = "document-window-\(UUID().uuidString)"

	// MARK: - DI

	lazy var storage: DocumentStorage<DocumentContent> = {
		return DocumentStorage<DocumentContent>(
			stateProvider: StateProvider<DocumentContent>(initialState: .empty),
			contentProvider: DataProvider(),
			undoManager: undoManager
		)
	}()

	lazy var analytics: any ConcreteAnalyticsServiceProtocol<DocumentAnalyticsEvent> =
		ConcreteAnalyticsService<DocumentAnalyticsEvent>()

	override func printOperation(
		withSettings printSettings: [NSPrintInfo.AttributeKey : Any]
	) throws -> NSPrintOperation {
		guard
			let windowController = self.windowControllers.first,
			let view = windowController.contentViewController?.view
		else {
			throw NSError(domain: NSCocoaErrorDomain, code: NSUserCancelledError, userInfo: [NSLocalizedDescriptionKey: "No content to print"])
		}
		let printInfo = NSPrintInfo.shared
		for (key, value) in printSettings {
			printInfo.dictionary()[key] = value
		}

		return NSPrintOperation(view: view, printInfo: printInfo)
	}

	// MARK: - Override

	override class var autosavesInPlace: Bool {
		return true
	}

	override func makeWindowControllers() {
		let windowController = makeDocumentWindowController()
		addWindowController(windowController)
	}

	#if DEBUG
	override func showWindows() {
		super.showWindows()
		for window in windowControllers.compactMap(\.window) {
			configureUITestingWindow(window)
		}
	}
	#endif

	override func data(ofType typeName: String) throws -> Data {
		do {
			return try storage.data(ofType: typeName)
		} catch let error as DocumentError {
			throw ErrorMapper.map(error: error)
		}
	}

	override func read(from data: Data, ofType typeName: String) throws {
		do {
			try storage.read(from: data, ofType: typeName)
			Task { await analytics.track(.read(type: typeName)) }
		} catch let error as DocumentError {
			Task { await analytics.track(.readError(error)) }
			throw ErrorMapper.map(error: error)
		}
	}
}

// MARK: - Private methods
private extension Document {

	func makeDocumentWindowController() -> NSWindowController {
		let contentViewController = DocumentAssembly.build(storage: storage)
		let window = NSWindow(
			contentRect: NSRect(x: 196, y: 240, width: 640, height: 480),
			styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
			backing: .buffered,
			defer: false
		)
		window.minSize = NSSize(width: 360, height: 240)
		window.contentViewController = contentViewController
		window.setContentSize(.init(width: 640, height: 480))
		window.isReleasedWhenClosed = false
		window.animationBehavior = .default

		let windowController = NSWindowController(window: window)
		windowController.windowFrameAutosaveName = windowFrameAutosaveName
		return windowController
	}

	#if DEBUG
	func configureUITestingWindow(_ window: NSWindow) {
		let environment = ProcessInfo.processInfo.environment
		guard CommandLine.arguments.contains("--UITesting"),
			  let width = environment["document_window_width"].flatMap(Double.init),
			  let height = environment["document_window_height"].flatMap(Double.init),
			  width.isFinite, height.isFinite,
			  width >= window.minSize.width, height >= window.minSize.height else {
			return
		}
		window.setFrame(NSRect(origin: window.frame.origin, size: NSSize(width: width, height: height)), display: true)
		window.center()
	}
	#endif
}
