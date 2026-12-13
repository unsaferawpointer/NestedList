//
//  Onboarding+Step.swift
//  CorePresentation
//
//  Created by Anton Cherkasov on 09.12.2026.
//

import Foundation

extension Onboarding {

	/// A change or pause in a scenario. A missing duration applies a change immediately.
	/// A missing transform holds the current state for the declared duration.
	/// Transforms must be deterministic and side-effect-free for replay and static presentation.
	struct Step<T> {

		let duration: Duration?
		let transform: ((inout T) -> Void)?

		init(
			duration: Duration? = nil,
			transform: ((inout T) -> Void)? = nil
		) {
			self.duration = duration
			self.transform = transform
		}
	}
}

// MARK: - Static presentation
extension Onboarding.Step {

	static func finalState(from initial: T, steps: [Self]) -> T {
		steps.reduce(into: initial) { state, step in
			step.transform?(&state)
		}
	}
}

// MARK: - Validation
extension Onboarding.Step {

	static func validateDurations(in steps: [Self]) -> Bool {
		for (index, step) in steps.enumerated() where (step.duration ?? .zero) < .zero {
			assertionFailure("Negative onboarding duration at step \(index)")
			return false
		}
		guard steps.isEmpty || steps.contains(where: { ($0.duration ?? .zero) > .zero }) else {
			assertionFailure("Onboarding scenario must contain a positive-duration step")
			return false
		}
		return true
	}
}
