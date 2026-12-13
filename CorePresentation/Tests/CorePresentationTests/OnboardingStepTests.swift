//
//  OnboardingStepTests.swift
//  CorePresentation
//
//  Created by Anton Cherkasov on 13.12.2026.
//

import Foundation
import Testing
@testable import CorePresentation

@MainActor struct OnboardingStepTests { }

// MARK: - Static presentation
extension OnboardingStepTests {

	@Test func finalState_appliesTransformsInOrderWithoutWaitingOrChangingTheInitialState() {
		// Arrange
		let initial = ["Initial"]
		let steps: [Onboarding.Step<[String]>] = [
			.init(duration: .seconds(3_600)),
			.init(duration: .seconds(10)) { $0.append("First") },
			.init(),
			.init { $0.append("Second") },
			.init(duration: .zero) { $0.reverse() },
			.init(duration: .seconds(3_600)) { $0.append("Final") }
		]

		// Act
		let final = Onboarding.Step.finalState(from: initial, steps: steps)
		let repeated = Onboarding.Step.finalState(from: initial, steps: steps)

		// Assert
		#expect(final == ["Second", "First", "Initial", "Final"])
		#expect(repeated == final)
		#expect(initial == ["Initial"])
	}

	@Test func finalState_supportsOptionalScalarStateAndEmptySteps() {
		// Arrange
		let steps: [Onboarding.Step<Int?>] = [
			.init { $0 = 4 },
			.init(duration: .seconds(60)) { $0 = ($0 ?? 0) * 2 }
		]

		// Act
		let final = Onboarding.Step.finalState(from: nil, steps: steps)
		let empty = Onboarding.Step<Int?>.finalState(from: nil, steps: [])

		// Assert
		#expect(final == 8)
		#expect(empty == nil)
	}
}
