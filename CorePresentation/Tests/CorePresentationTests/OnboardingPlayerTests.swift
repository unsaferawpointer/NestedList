import Foundation
import Testing
@testable import CorePresentation

@MainActor struct OnboardingPlayerTests { }

// MARK: - Generic state
extension OnboardingPlayerTests {

	@Test func scalarState_appliesStepsAndRestoresInitialValueOnRepeat() async {
		// Arrange
		let steps: [Onboarding.Step<Int>] = [
			.init(),
			.init(duration: .seconds(1)),
			.init { $0 += 2 },
			.init(duration: .milliseconds(250)) { $0 *= 2 },
			.init(duration: .seconds(2))
		]
		let clock = ManualSleeper()
		let sut = OnboardingPlayer(initial: 1, steps: steps, sleep: clock.sleep)
		let run = Task { await sut.run() }

		// Act / Assert
		await clock.waitForRequests(1)
		#expect(sut.state == 1)
		clock.advance()
		await clock.waitForRequests(2)
		#expect(sut.state == 6)
		clock.advance()
		await clock.waitForRequests(3)
		#expect(sut.state == 6)
		clock.advance()
		await clock.waitForRequests(4)
		#expect(sut.state == 1)
		clock.advance()
		await clock.waitForRequests(5)
		#expect(sut.state == 6)
		#expect(clock.durations == [.seconds(1), .milliseconds(250), .seconds(2), .seconds(1), .milliseconds(250)])
		run.cancel()
		clock.advance()
		await run.value
	}

	@Test func customState_updatesMultiplePropertiesAndStopsAfterCancellation() async {
		// Arrange
		let initial = PlayerState(count: 0, title: "Waiting", isComplete: false)
		let steps: [Onboarding.Step<PlayerState>] = [
			.init {
				$0.count += 1
				$0.title = "Playing"
			},
			.init(duration: .seconds(1)),
			.init { $0.isComplete = true }
		]
		let clock = ManualSleeper()
		let sut = OnboardingPlayer(initial: initial, steps: steps, sleep: clock.sleep)
		let run = Task { await sut.run() }
		await clock.waitForRequests(1)

		// Act
		run.cancel()
		clock.advance()
		await run.value

		// Assert
		#expect(sut.state.count == 1)
		#expect(sut.state.title == "Playing")
		#expect(!sut.state.isComplete)
		#expect(initial.count == 0)
		#expect(initial.title == "Waiting")
		#expect(clock.durations == [.seconds(1)])
	}

	@Test func emptySteps_keepScalarStateWithoutSleeping() async {
		// Arrange
		let clock = ManualSleeper()
		let sut = OnboardingPlayer(initial: "Static", steps: [], sleep: clock.sleep)

		// Act
		await sut.run()

		// Assert
		#expect(sut.state == "Static")
		#expect(clock.durations.isEmpty)
	}
}

// MARK: - Repeating playback
extension OnboardingPlayerTests {

	@Test func playback_consumesEveryDurationAndRepeatsFromInitialState() async {
		// Arrange
		let initial = [item()]
		let steps = makeSteps {
			Onboarding.Step<[OnboardingItem]>(duration: .milliseconds(600))
			Onboarding.Step<[OnboardingItem]>(duration: .milliseconds(250)) { $0[0].isSelected = true }
			Onboarding.Step<[OnboardingItem]>(duration: .milliseconds(300)) { $0[0].title.strikethrough = true }
		}
		let clock = ManualSleeper()
		let sut = OnboardingPlayer(initial: initial, steps: steps, sleep: clock.sleep)
		let run = Task { await sut.run() }

		// Act / Assert: release each declared duration explicitly.
		await clock.waitForRequests(1)
		#expect(sut.state == initial)
		clock.advance()
		await clock.waitForRequests(2)
		#expect(sut.state[0].isSelected)
		#expect(!sut.state[0].title.strikethrough)
		clock.advance()
		await clock.waitForRequests(3)
		#expect(sut.state == Onboarding.Step.finalState(from: initial, steps: steps))
		clock.advance()
		await clock.waitForRequests(4)
		#expect(sut.state == initial)
		#expect(clock.durations == [.milliseconds(600), .milliseconds(250), .milliseconds(300), .milliseconds(600)])
		run.cancel()
		clock.advance()
		await run.value
	}

	@Test func zeroDurationSteps_doNotSleepButNoOpChangesKeepTheirDuration() async {
		// Arrange
		let initial = [item()]
		let steps = makeSteps {
			Onboarding.Step<[OnboardingItem]>(duration: .zero)
			Onboarding.Step<[OnboardingItem]> { $0.removeAll() }
			Onboarding.Step<[OnboardingItem]>(duration: .seconds(1)) { _ in }
		}
		let clock = ManualSleeper()
		let sut = OnboardingPlayer(initial: initial, steps: steps, sleep: clock.sleep)
		let run = Task { await sut.run() }

		// Act
		await clock.waitForRequests(1)
		run.cancel()
		clock.advance()
		await run.value

		// Assert
		#expect(sut.state.isEmpty)
		#expect(clock.durations == [.seconds(1)])
	}

	@Test func trailingWait_holdsFinalStateAndReplaysChangesFromInitialState() async {
		// Arrange
		let initial = [item()]
		var evaluations = 0
		var final = initial
		final[0].isSelected = true
		let steps = makeSteps {
			Onboarding.Step<[OnboardingItem]>(duration: .seconds(1))
			Onboarding.Step<[OnboardingItem]> { items in
				evaluations += 1
				items[0].isSelected = true
			}
			Onboarding.Step<[OnboardingItem]>(duration: .seconds(2))
		}
		let clock = ManualSleeper()
		let sut = OnboardingPlayer(initial: initial, steps: steps, sleep: clock.sleep)
		let run = Task { await sut.run() }

		// Act / Assert
		for cycle in 0..<3 {
			await clock.waitForRequests(cycle * 2 + 1)
			#expect(sut.state == initial)
			clock.advance()
			await clock.waitForRequests(cycle * 2 + 2)
			#expect(sut.state == final)
			#expect(evaluations == cycle + 1)
			if cycle < 2 { clock.advance() }
		}
		run.cancel()
		clock.advance()
		await run.value
		#expect(clock.durations == [.seconds(1), .seconds(2), .seconds(1), .seconds(2), .seconds(1), .seconds(2)])
	}

	@Test func emptySteps_keepItemStateStatic() async {
		// Arrange
		let initial = [item()]
		let steps = makeSteps { }
		let clock = ManualSleeper()
		let sut = OnboardingPlayer(initial: initial, steps: steps, sleep: clock.sleep)

		// Act
		await sut.run()

		// Assert
		#expect(sut.state == initial)
		#expect(clock.durations.isEmpty)
	}
}

// MARK: - Task cancellation and ownership
extension OnboardingPlayerTests {

	@Test(arguments: [false, true])
	func cancellation_preventsNextPublication(duringChange: Bool) async {
		// Arrange
		let initial = [item()]
		let steps = makeSteps {
			Onboarding.Step<[OnboardingItem]>(duration: duringChange ? .seconds(1) : .zero) { $0[0].isSelected = true }
			Onboarding.Step<[OnboardingItem]>(duration: duringChange ? .zero : .seconds(1))
			Onboarding.Step<[OnboardingItem]> { $0.removeAll() }
		}
		let clock = ManualSleeper()
		let sut = OnboardingPlayer(initial: initial, steps: steps, sleep: clock.sleep)
		let run = Task { await sut.run() }
		await clock.waitForRequests(1)
		let frozen = sut.state

		// Act
		run.cancel()
		clock.advance()
		await run.value

		// Assert
		#expect(sut.state == frozen)
		#expect(clock.durations.count == 1)
	}

	@Test func restart_cancelledTaskCannotOverwriteNewCycle() async {
		// Arrange
		let initial = [item()]
		let steps = waitingSteps()
		let clock = ManualSleeper()
		let sut = OnboardingPlayer(initial: initial, steps: steps, sleep: clock.sleep)
		let oldRun = Task { await sut.run() }
		await clock.waitForRequests(1)

		// Act
		oldRun.cancel()
		let newRun = Task { await sut.run() }
		await clock.waitForRequests(2)
		clock.advance()
		await oldRun.value

		// Assert
		#expect(sut.state == initial)
		clock.advance()
		await clock.waitForRequests(3)
		#expect(sut.state == Onboarding.Step.finalState(from: initial, steps: steps))
		newRun.cancel()
		clock.advance()
		await newRun.value
	}

	@Test func replacement_usesIndependentPlayerForNewState() async {
		// Arrange
		let firstInitial = [item()]
		let firstSteps = waitingSteps()
		let secondInitial = [item("Replacement")]
		let clock = ManualSleeper()
		let oldPlayer = OnboardingPlayer(initial: firstInitial, steps: firstSteps, sleep: clock.sleep)
		let newPlayer = OnboardingPlayer(initial: secondInitial, steps: [], sleep: clock.sleep)
		let oldRun = Task { await oldPlayer.run() }
		await clock.waitForRequests(1)

		// Act
		oldRun.cancel()
		await newPlayer.run()
		clock.advance()
		await oldRun.value

		// Assert
		#expect(newPlayer.state == secondInitial)
		#expect(oldPlayer.state == firstInitial)
		#expect(clock.durations.count == 1)
	}

	@Test func presentations_haveIndependentPlaybackState() async {
		// Arrange
		let initial = [item()]
		let steps = waitingSteps()
		let firstClock = ManualSleeper()
		let secondClock = ManualSleeper()
		let first = OnboardingPlayer(initial: initial, steps: steps, sleep: firstClock.sleep)
		let second = OnboardingPlayer(initial: initial, steps: steps, sleep: secondClock.sleep)
		let firstRun = Task { await first.run() }
		let secondRun = Task { await second.run() }
		await firstClock.waitForRequests(1)
		await secondClock.waitForRequests(1)

		// Act
		firstClock.advance()
		await firstClock.waitForRequests(2)

		// Assert
		#expect(first.state == Onboarding.Step.finalState(from: initial, steps: steps))
		#expect(second.state == initial)
		firstRun.cancel()
		secondRun.cancel()
		firstClock.advance()
		secondClock.advance()
		await firstRun.value
		await secondRun.value
	}
}

#if DEBUG && os(macOS)
// MARK: - Duration validation
extension OnboardingPlayerTests {

	@Test func negativeDuration_assertsBeforePlayback() async {
		// Arrange
		let expectedMessage = "Negative onboarding duration at step 1"

		// Act
		let result = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
			await MainActor.run {
				_ = OnboardingPlayer(initial: 0, steps: [
					Onboarding.Step<Int> { _ in fatalError("Transformation ran before validation") },
					Onboarding.Step<Int>(duration: .seconds(-1))
				])
			}
		}

		// Assert
		let diagnostic = String(decoding: result?.standardErrorContent ?? [], as: UTF8.self)
		#expect(diagnostic.contains(expectedMessage))
	}

	@Test func stepsWithoutPositiveDuration_assertInsteadOfStartingABusyLoop() async {
		// Arrange
		let expectedMessage = "Onboarding scenario must contain a positive-duration step"

		// Act
		let zero = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
			await MainActor.run {
				_ = OnboardingPlayer(initial: 0, steps: [Onboarding.Step<Int>(duration: .zero)])
			}
		}
		let omitted = await #expect(processExitsWith: .failure, observing: [\.standardErrorContent]) {
			await MainActor.run {
				_ = OnboardingPlayer(initial: 0, steps: [Onboarding.Step<Int> { $0 += 1 }])
			}
		}

		// Assert
		let zeroDiagnostic = String(decoding: zero?.standardErrorContent ?? [], as: UTF8.self)
		let omittedDiagnostic = String(decoding: omitted?.standardErrorContent ?? [], as: UTF8.self)
		#expect(zeroDiagnostic.contains(expectedMessage))
		#expect(omittedDiagnostic.contains(expectedMessage))
	}
}
#elseif !DEBUG
// MARK: - Validation fallback
extension OnboardingPlayerTests {

	@Test func invalidDurations_keepInitialStateWithoutPlayback() async {
		// Arrange
		let clock = ManualSleeper()
		let negative = OnboardingPlayer(initial: 42, steps: [Onboarding.Step<Int>(duration: .seconds(-1))], sleep: clock.sleep)
		let zero = OnboardingPlayer(initial: 42, steps: [Onboarding.Step<Int> { $0 += 1 }], sleep: clock.sleep)

		// Act
		await negative.run()
		await zero.run()

		// Assert
		#expect(negative.state == 42)
		#expect(zero.state == 42)
		#expect(clock.durations.isEmpty)
	}
}
#endif

// MARK: - Nested data structs
private extension OnboardingPlayerTests {

	struct PlayerState {
		var count: Int
		var title: String
		var isComplete: Bool
	}

	func item(_ title: String = "Task") -> OnboardingItem {
		OnboardingItemBuilder(title: title).build()
	}

	func makeSteps(
		@AnimationBuilder<[OnboardingItem]> content: () -> [Onboarding.Step<[OnboardingItem]>]
	) -> [Onboarding.Step<[OnboardingItem]>] {
		content()
	}

	@AnimationBuilder<[OnboardingItem]>
	func waitingSteps() -> [Onboarding.Step<[OnboardingItem]>] {
		Onboarding.Step<[OnboardingItem]>(duration: .seconds(1))
		Onboarding.Step<[OnboardingItem]> { $0[0].isSelected = true }
		Onboarding.Step<[OnboardingItem]>(duration: .seconds(1))
	}

	/// Deliberately ignores cancellation to exercise obsolete-run protection.
	@MainActor final class ManualSleeper {

		var durations: [Duration] = []
		private var pending: [CheckedContinuation<Void, any Error>] = []
		private var observers: [(Int, CheckedContinuation<Void, Never>)] = []

		func sleep(_ duration: Duration) async throws {
			try await withCheckedThrowingContinuation { continuation in
				durations.append(duration)
				pending.append(continuation)
				let ready = observers.filter { $0.0 <= durations.count }
				observers.removeAll { $0.0 <= durations.count }
				for (_, observer) in ready { observer.resume() }
			}
		}

		func waitForRequests(_ count: Int) async {
			guard durations.count < count else { return }
			await withCheckedContinuation { observers.append((count, $0)) }
		}

		func advance() {
			pending.removeFirst().resume()
		}
	}
}
