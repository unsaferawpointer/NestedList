//
//  OnboardingSceneView.swift
//  CorePresentation
//
//  Created by Anton Cherkasov on 20.11.2026.
//

import SwiftUI

@MainActor struct OnboardingSceneView {

	@Environment(\.accessibilityReduceMotion) private var reduceMotion
	@Environment(\.scenePhase) private var scenePhase
	@Environment(\.itemScale) private var itemScale
	@State private var player: OnboardingPlayer<OnboardingList>

	let initial: OnboardingList
	let steps: [Onboarding.Step<OnboardingList>]
	let isActive: Bool

	init(
		initial: OnboardingList,
		steps: [Onboarding.Step<OnboardingList>],
		isActive: Bool = true
	) {
		self.initial = initial
		self.steps = steps
		self.isActive = isActive
		self._player = State(initialValue: OnboardingPlayer(
			initial: initial,
			steps: steps
		))
	}
}

// MARK: - View
extension OnboardingSceneView: View {

	var body: some View {
		let state = reduceMotion ? Onboarding.Step.finalState(from: initial, steps: steps) : player.state
		VStack(spacing: 0) {
			List {
				ForEach(state.visibleItems) { item in
					OnboardingItemView(model: item)
						.listRowBackground(Color.clear)
						.listRowSeparator(.hidden)
						.listRowInsets(
							.init(top: 0, leading: 8 * itemScale, bottom: 0, trailing: 8 * itemScale)
						)
						.transition(.opacity.combined(with: .move(edge: .top)))
				}
			}
			.listStyle(.plain)
			.scrollContentBackground(.hidden)
			.environment(\.defaultMinListRowHeight, 0)
			.padding(.top, 24)

			if !state.focusPath.isEmpty {
				Divider()
				OnboardingPathView(items: state.focusPath)
					.frame(maxWidth: .infinity)
					.frame(minHeight: 20 * itemScale)
					.padding(.vertical, 6 * itemScale)
					.transition(.opacity)
			}
		}
		.allowsHitTesting(false)
		.accessibilityHidden(true)
		.transaction { transaction in
			if reduceMotion {
				transaction.animation = nil
				transaction.disablesAnimations = true
			}
		}
		.task(id: isActive && scenePhase == .active && !reduceMotion) {
			guard isActive, scenePhase == .active, !reduceMotion else {
				return
			}
			await player.run()
		}
	}
}
