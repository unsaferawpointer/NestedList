## 1. Editable sample document preparation

- [x] 1.1 Extend the existing application page object to open a disposable `.nlist` fixture copy via File → Open and the system Go to Folder interaction. Use this path in one existing promotional scenario and verify on macOS that its document opens for editing without the `Locked` status. Diagnose access failures before changing the chosen opening approach.
- [x] 1.2 Apply the verified document-opening path to all screenshot scenarios, handling document and dialog readiness and cleanup of temporary fixture copies after successful or failed tests.

## 2. Promotional test organization

- [x] 2.1 Rename `macOSScreenshotTests.swift` and the test suite to `PromoScreenshotTests`, retaining the existing five scenario method names and their fixture resources.
- [x] 2.2 Create `PromoScreenshots.xctestplan` with the English/US configuration and only the promotional suite selected. Register it in the shared macOS scheme as a selectable test plan, exclude the suite from the ordinary plan, and verify both plans' resolved test selections.

## 3. Reproducible capture conditions

- [x] 3.1 Review the scenario preparation and cleanup so document frames remain exactly 580 × 580 points, appearance is explicitly selected, and the previous system appearance is restored on completion or failure.
- [x] 3.2 Document the required neutral capture profile, including wallpaper tinting, and compare the native window images on contrasting desktop backgrounds to identify any remaining backdrop-dependent colors.
- [x] 3.3 If the comparison demonstrates a remaining background dependency, introduce a promotional-test-only neutral backing window as described in the design. Verify that native capture excludes the backing window and that its lifecycle is cleaned up correctly. Record the comparison result if the documented capture profile already provides consistent rendering.

## 4. Capture validation and execution

- [x] 4.1 Verify the five existing scenario states against the `promo/screenshots` specification, including the collapsed plan branches, both attached picker sheets, and the three-level focus path containing the eight focused tasks.
- [x] 4.2 Ensure window selection and capture validation preserve native pixel resolution, system shadow, transparent surroundings, and the expected appearance, retaining each PNG with its stable attachment name and `.keepAlways` lifetime.
- [x] 4.3 Run the `PromoScreenshots` plan on macOS, inspect all five named PNG attachments, and verify editable document titles, scene states, window geometry, and cleanup after execution. Verify the ordinary test plan excludes promotional captures.
