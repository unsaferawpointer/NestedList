import DesignSystem
import Foundation

@MainActor enum OnboardingItemsFactory {

	private static let localization = OnboardingItemsLocalization()
}

// MARK: - Item creation
extension OnboardingItemsFactory {

	static func makeItems(for scenario: Onboarding.Feature.Scenario) -> [OnboardingItem] {
		switch scenario {
		case .subitems:
			[
				section(localization.appUpdateTitle, id: String.appUpdate),
				task(localization.releaseNotesTitle, id: String.releaseNotes),
				task(localization.testVersionTitle, id: String.testVersion),
				task(localization.updateScreenshotsTitle, id: String.updateScreenshots)
			]
		case .customization:
			[
				section(localization.projectsTitle, id: String.projects),
				task(localization.releaseChecklistTitle, id: String.releaseChecklist),
				task(localization.releaseNotesTitle, id: String.releaseNotes),
				section(localization.todayTitle, id: String.today),
				task(localization.respondToFeedbackTitle, id: String.respondToFeedback)
			]
		case .mirrors:
			[
				section(localization.appUpdateTitle, id: String.appUpdate, icon: .init(name: .squareStack, token: .primary)),
				task(localization.releaseChecklistTitle, id: String.releaseChecklist),
				section(localization.todayTitle, id: String.today, icon: .init(name: .calendar, token: .red)),
				task(localization.respondToFeedbackTitle, id: String.respondToFeedback)
			]
		}
	}
}

// MARK: - Private methods
private extension OnboardingItemsFactory {

	static func section(
		_ title: String,
		id: String,
		icon: IconConfiguration = .init(name: nil, token: .primary)
	) -> OnboardingItem {
		OnboardingItemBuilder(title: .init(value: title, style: .headline))
			.icon(icon)
			.state(.expanded)
			.build(id: id)
	}

	static func task(_ title: String, id: String) -> OnboardingItem {
		OnboardingItemBuilder(title: title)
			.icon(.init(name: .asteriskPoint, token: .primary))
			.level(1)
			.build(id: id)
	}
}
