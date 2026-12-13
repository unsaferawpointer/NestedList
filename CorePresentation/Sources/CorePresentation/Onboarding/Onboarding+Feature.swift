//
//  Onboarding+Feature.swift
//  CorePresentation
//
//  Created by Anton Cherkasov on 01.05.2025.
//

import Foundation

// MARK: - Nested data structs
public extension Onboarding {

	@MainActor struct Feature {

		public var id: String

		let title: String
		let subtitle: String
		let initial: OnboardingList
		let steps: [Onboarding.Step<OnboardingList>]

		// MARK: - Initialization

		public init(
			id: String = UUID().uuidString,
			title: String,
			subtitle: String,
			scenario: Scenario
		) {
			self.id = id
			self.title = title
			self.subtitle = subtitle
			let initial = scenario.makeInitialState()
			self.initial = initial
			self.steps = scenario.makeSteps(initial: initial)
		}
	}
}

// MARK: - Identifiable
extension Onboarding.Feature: Identifiable { }

// MARK: - Static presentation
extension Onboarding.Feature {

	var finalState: OnboardingList {
		Onboarding.Step.finalState(from: initial, steps: steps)
	}
}

// MARK: - Nested data structs
public extension Onboarding.Feature {

	enum Scenario {
		case subitems
		case customization
		case mirrors
	}
}

// MARK: - Private methods
private extension Onboarding.Feature.Scenario {

	@MainActor func makeInitialState() -> OnboardingList {
		switch self {
		case .subitems:
			return OnboardingList(items: OnboardingItemsFactory.makeItems())
		case .customization:
			let initial = Self.subitems.makeInitialState()
			return Onboarding.Step.finalState(from: initial, steps: Onboarding.makeSubitemsSteps(initial: initial))
		case .mirrors:
			let initial = Self.customization.makeInitialState()
			return Onboarding.Step.finalState(from: initial, steps: Onboarding.makeCustomizationSteps())
		}
	}

	@MainActor func makeSteps(initial: OnboardingList) -> [Onboarding.Step<OnboardingList>] {
		switch self {
		case .subitems:
			Onboarding.makeSubitemsSteps(initial: initial)
		case .customization:
			Onboarding.makeCustomizationSteps()
		case .mirrors:
			Onboarding.makeMirrorsSteps(initial: initial)
		}
	}
}
