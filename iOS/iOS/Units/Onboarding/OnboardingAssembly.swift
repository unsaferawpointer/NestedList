//
//  OnboardingAssembly.swift
//  iOS
//
//  Created by Anton Cherkasov on 01.05.2025.
//

import UIKit
import SwiftUI
import CoreModule
import CorePresentation

@MainActor final class OnboardingAssembly {

	static func build(
		settingsProvider: any StateProviderProtocol<Settings>,
		for version: Version,
		in scene: UIWindowScene
	) -> UIViewController? {
		return buildViewController(settingsProvider: settingsProvider, version: version, scene: scene)
	}
}

// MARK: - Helpers
private extension OnboardingAssembly {

	static func buildViewController(
		settingsProvider: any StateProviderProtocol<Settings>,
		version: Version,
		scene: UIWindowScene
	) -> UIViewController? {
		let features = OnboardingFactory.build()
		guard !features.isEmpty else {
			return nil
		}
		let view = OnboardingContent(scene: scene, features: features) {
			settingsProvider.state.lastOnboardingVersion = .init(rawValue: version.rawValue)
		}
		return UIHostingController(rootView: view)
	}
}

@MainActor private struct OnboardingContent {

	@State private var isSceneActive = false

	let scene: UIWindowScene
	let features: [Onboarding.Feature]
	let onComplete: @MainActor @Sendable () -> Void
}

// MARK: - View
extension OnboardingContent: View {

	var body: some View {
		OnboardingView(features: features, onComplete: onComplete)
			.environment(\.scenePhase, isSceneActive ? .active : .inactive)
			.onAppear {
				isSceneActive = scene.activationState == .foregroundActive
			}
			.onReceive(NotificationCenter.default.publisher(for: UIScene.didActivateNotification, object: scene)) { _ in
				isSceneActive = true
			}
			.onReceive(NotificationCenter.default.publisher(for: UIScene.willDeactivateNotification, object: scene)) { _ in
				isSceneActive = false
			}
	}
}
