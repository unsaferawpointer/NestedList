//
//  AnimationBuilderTests.swift
//  CorePresentation
//
//  Created by Anton Cherkasov on 12.12.2026.
//

import Foundation
import Testing
@testable import CorePresentation

@MainActor struct AnimationBuilderTests { }

// MARK: - Generic state and composition
extension AnimationBuilderTests {

	@Test(arguments: [false, true])
	func composition_preservesOrderAcrossLoopsArraysAndBranches(includesOptionalSteps: Bool) {
		// Arrange
		let steps = collectionSteps(includesOptionalSteps: includesOptionalSteps)
		let expected = includesOptionalSteps ? [1, 2, 3, 4, 5, 6] : [1, 2, 3, 7]
		var values: [Int] = []

		// Act
		for step in steps {
			step.transform?(&values)
		}

		// Assert
		#expect(values == expected)
		#expect(steps.first?.duration == .seconds(1))
		#expect(steps.first?.transform == nil)
		#expect(steps.dropFirst().allSatisfy { $0.duration == nil })
	}

	@Test func scalarState_composesTransformsWithoutAnItemCollection() {
		// Arrange
		let steps = scalarSteps()
		var value = 1

		// Act
		for step in steps {
			step.transform?(&value)
		}

		// Assert
		#expect(value == 22)
		#expect(steps.map(\.duration) == [nil, .milliseconds(250)])
	}
}

// MARK: - Nested data structs
private extension AnimationBuilderTests {

	@AnimationBuilder<[Int]>
	func collectionSteps(includesOptionalSteps: Bool) -> [Onboarding.Step<[Int]>] {
		Onboarding.Step<[Int]>(duration: .seconds(1))
		for value in 1...3 {
			Onboarding.Step<[Int]> { $0.append(value) }
		}
		if includesOptionalSteps {
			[
				Onboarding.Step<[Int]> { $0.append(4) },
				Onboarding.Step<[Int]> { $0.append(5) }
			]
		}
		if includesOptionalSteps {
			Onboarding.Step<[Int]> { $0.append(6) }
		} else {
			Onboarding.Step<[Int]> { $0.append(7) }
		}
	}

	@AnimationBuilder<Int>
	func scalarSteps() -> [Onboarding.Step<Int>] {
		Onboarding.Step<Int> { $0 += 10 }
		Onboarding.Step<Int>(duration: .milliseconds(250)) { $0 *= 2 }
	}
}
