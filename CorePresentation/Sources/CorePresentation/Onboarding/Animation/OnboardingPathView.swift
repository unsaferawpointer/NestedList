import SwiftUI

@MainActor struct OnboardingPathView {

	@Environment(\.itemScale) private var itemScale

	@ScaledMetric(relativeTo: .callout) private var fontSize: CGFloat = 13
	@ScaledMetric(relativeTo: .caption) private var separatorSize: CGFloat = 10

	let items: [OnboardingItem]
}

// MARK: - View
extension OnboardingPathView: View {

	var body: some View {
		HStack(spacing: 2 * itemScale) {
			component(title: OnboardingLocalization.documentTitle)
			ForEach(items) { item in
				Image(systemName: "chevron.forward")
					.font(.system(size: separatorSize * itemScale, weight: .semibold))
					.foregroundStyle(.secondary)
					.fixedSize()
				component(title: item.title.value, isSelected: item.isSelected)
			}
		}
		.frame(maxWidth: .infinity, alignment: .leading)
		.allowsHitTesting(false)
		.accessibilityHidden(true)
	}
}

// MARK: - Private methods
private extension OnboardingPathView {

	func component(title: String, isSelected: Bool = false) -> some View {
		Text(title)
			.font(.system(size: fontSize * itemScale))
			.foregroundStyle(.primary)
			.lineLimit(1)
			.truncationMode(.middle)
			.padding(.horizontal, 8 * itemScale)
			.padding(.vertical, 3 * itemScale)
			.background {
				RoundedRectangle(cornerRadius: 8 * itemScale)
					.fill(isSelected ? Color.accentColor.opacity(0.15) : .clear)
			}
	}
}

#Preview("Selected path") {
	var list = OnboardingList(items: OnboardingItemsFactory.makeItems(for: .focus))
	list.focus(on: String.appUpdate)
	list.select(ids: [String.projects])
	return OnboardingPathView(items: list.focusPath)
		.environment(\.itemScale, 2)
		.frame(width: 632)
		.padding()
}

#Preview("Selected path: narrow width") {
	var list = OnboardingList(items: OnboardingItemsFactory.makeItems(for: .focus))
	list.focus(on: String.appUpdate)
	list.select(ids: [String.projects])
	return OnboardingPathView(items: list.focusPath)
		.environment(\.itemScale, 2)
		.frame(width: 300)
		.padding()
}
