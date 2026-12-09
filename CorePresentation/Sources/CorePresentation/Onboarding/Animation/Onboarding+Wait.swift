//
//  Onboarding+Wait.swift
//  CorePresentation
//
//  Created by Anton Cherkasov on 20.11.2026.
//

extension Onboarding {

	/// Holds the current state for the declared duration.
	struct Wait {

		let duration: Duration

		init(_ duration: Duration) {
			self.duration = duration
		}
	}
}
