import Foundation

@MainActor enum OnboardingItemsFactory {

	private static let localization = OnboardingItemsLocalization()
}

// MARK: - Item creation
extension OnboardingItemsFactory {

	static func makeItems() -> [OnboardingItem] {
		[
			OnboardingItemBuilder(title: .init(value: localization.projectsTitle, style: .headline))
				.icon(.init(name: nil, token: .primary))
				.state(.expanded)
				.build(id: String.projects),
			OnboardingItemBuilder(title: .init(value: localization.appUpdateTitle, style: .headline))
				.icon(.init(name: .asteriskPoint, token: .primary))
				.state(.expanded)
				.level(1)
				.build(id: String.appUpdate),
			OnboardingItemBuilder(title: localization.releaseNotesTitle)
				.icon(.init(name: .asteriskPoint, token: .primary))
				.level(2)
				.build(),
			OnboardingItemBuilder(title: .init(value: localization.testVersionTitle))
				.icon(.init(name: .asteriskPoint, token: .primary))
				.state(.leaf)
				.level(2)
				.build(),
			OnboardingItemBuilder(title: localization.submitUpdateTitle)
				.icon(.init(name: .asteriskPoint, token: .primary))
				.level(2)
				.build(),
			OnboardingItemBuilder(title: localization.updateScreenshotsTitle)
				.icon(.init(name: .asteriskPoint, token: .primary))
				.level(2)
				.build(),
			OnboardingItemBuilder(title: localization.frequentlyAskedQuestionsTitle)
				.icon(.init(name: .asteriskPoint, token: .primary))
				.level(2)
				.build(),
			OnboardingItemBuilder(title: .init(value: localization.appWebsiteTitle, style: .headline))
				.icon(.init(name: .asteriskPoint, token: .primary))
				.state(.expanded)
				.level(1)
				.build(),
			OnboardingItemBuilder(title: .init(value: localization.todayTitle, style: .headline))
				.icon(.init(name: nil, token: .primary))
				.state(.expanded)
				.build(id: String.today),
			OnboardingItemBuilder(title: .init(value: localization.testVersionTitle))
				.icon(.init(name: .asteriskPoint, token: .primary))
				.state(.leaf)
				.icon(.init(name: .linkPoint, token: .primary))
				.level(1)
				.build(),
			OnboardingItemBuilder(title: localization.updateScreenshotsTitle)
				.icon(.init(name: .linkPoint, token: .primary))
				.level(1)
				.build(),
			OnboardingItemBuilder(title: localization.respondToFeedbackTitle)
				.level(1)
				.build()
		]
	}
}

