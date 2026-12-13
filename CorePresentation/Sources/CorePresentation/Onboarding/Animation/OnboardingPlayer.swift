//
//  OnboardingPlayer.swift
//  CorePresentation
//
//  Created by Anton Cherkasov on 20.11.2026.
//

import Observation
import SwiftUI

/// Repeats steps from the initial state until its owning task is cancelled.
/// State should have value semantics so each cycle can restore its initial value.
@MainActor @Observable
final class OnboardingPlayer<T> {

	private(set) var state: T

	private let initial: T
	private let steps: [Onboarding.Step<T>]
	private let sleep: @MainActor (Duration) async throws -> Void

	init(
		initial: T,
		steps: [Onboarding.Step<T>],
		sleep: @escaping @MainActor (Duration) async throws -> Void = {
			try await ContinuousClock().sleep(for: $0)
		}
	) {
		self.initial = initial
		self.state = initial
		self.steps = Onboarding.Step<T>.validateDurations(in: steps) ? steps : []
		self.sleep = sleep
	}
}

// MARK: - Playback
extension OnboardingPlayer {

	/// The presentation owns a single task and cancels it before restarting.
	func run() async {
		guard !steps.isEmpty else {
			return
		}
		do {
			while !Task.isCancelled {
				publish { $0 = initial }
				for step in steps {
					try Task.checkCancellation()
					let duration = step.duration ?? .zero
					if let transform = step.transform {
						publish(transform, duration: step.duration)
					}
					if duration > .zero {
						try await sleep(duration)
					}
				}
			}
		} catch {
			// Cancellation leaves the last committed state in place.
		}
	}
}

// MARK: - Private methods
private extension OnboardingPlayer {

	func publish(
		_ transform: (inout T) -> Void,
		duration: Duration? = nil
	) {
		let animation = animation(for: duration)
		var transaction = Transaction(animation: animation)
		transaction.disablesAnimations = animation == nil
		withTransaction(transaction) {
			transform(&state)
		}
	}

	func animation(for duration: Duration?) -> Animation? {
		guard let duration, duration > .zero else {
			return nil
		}
		let components = duration.components
		let seconds = Double(components.seconds)
			+ Double(components.attoseconds) / 1e18
		return .easeInOut(duration: seconds)
	}
}
