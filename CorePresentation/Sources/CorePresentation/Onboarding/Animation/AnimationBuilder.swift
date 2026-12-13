//
//  AnimationBuilder.swift
//  CorePresentation
//
//  Created by Anton Cherkasov on 10.12.2026.
//

@resultBuilder
enum AnimationBuilder<T> { }

// MARK: - Building
extension AnimationBuilder {

	static func buildExpression(_ expression: Onboarding.Step<T>) -> [Onboarding.Step<T>] {
		[expression]
	}

	static func buildExpression(_ operations: [Onboarding.Step<T>]) -> [Onboarding.Step<T>] {
		operations
	}

	static func buildBlock(_ components: [Onboarding.Step<T>]...) -> [Onboarding.Step<T>] {
		components.flatMap { $0 }
	}

	static func buildArray(_ components: [[Onboarding.Step<T>]]) -> [Onboarding.Step<T>] {
		components.flatMap { $0 }
	}

	static func buildOptional(_ component: [Onboarding.Step<T>]?) -> [Onboarding.Step<T>] {
		component ?? []
	}

	static func buildEither(first component: [Onboarding.Step<T>]) -> [Onboarding.Step<T>] {
		component
	}

	static func buildEither(second component: [Onboarding.Step<T>]) -> [Onboarding.Step<T>] {
		component
	}
}
