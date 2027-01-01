## Context

See `proposal.md` for the motivation and `specs/promo/screenshots/spec.md` for the expected outputs. The macOS UI test target already contains five capture scenarios, two bundled `.nlist` fixtures, document and application page objects, and a native-window capture helper. The current suite participates in the ordinary test plan and opens a copy of each fixture from the UI test runner's temporary directory via `XCUIApplication.open(_:)`. The resulting document windows display `Locked`.

The application uses App Sandbox with the user-selected read/write entitlement. Its existing Debug window configuration supports exact document-window dimensions during UI testing. The capture helper uses WindowServer window identification and the native macOS window capture utility, including attached sheets.

## Goals / Non-Goals

**Goals**

- Make the screenshot suite independently discoverable and runnable in Xcode.
- Use normal document-opening behavior to acquire editable test documents.
- Reuse the existing fixtures, capture states, geometry, and native capture mechanism.
- Establish consistent visual conditions while keeping changes to the developer's desktop session temporary.

**Non-goals**

- App Store slide composition, marketing copy, localization beyond the existing English capture configuration, upload, and automated extraction from test results.
- New document formats or production document-lifecycle behaviors.

## Decisions

### Keep a dedicated test plan inside the existing macOS target

Rename `macOSScreenshotTests.swift` and its XCTest case class to `PromoScreenshotTests`. Add `PromoScreenshots.xctestplan` to the macOS scheme as a selectable, non-default plan. It selects only `PromoScreenshotTests` in the existing UI test target. The regular `macOS.xctestplan` excludes that suite and continues to select the ordinary tests. Use the existing English language and US region configuration.

A separate target or a separate scheme would duplicate configuration and build dependencies. Test-plan selection is sufficient to let developers request capture runs while keeping normal test runs free from screen-capture and appearance-switching dependencies.

### Open fixture copies through the normal Open panel

Keep `Plan.nlist` and `Plan-Focus.nlist` in the UI test bundle. For each scenario, create a unique temporary directory and copy the chosen fixture to `Plan.nlist`. Ensure the copy has ordinary writable file attributes. Launch the application in the existing UI test mode with the desired window dimensions and onboarding suppression, then use the existing `AppPage.openDoc()` interaction to present the Open panel. Navigate to the copied file using the system Go to Folder interaction and confirm opening. Wait for the document window and its expected content before continuing.

This goes through the user's normal file-selection path, which grants the sandboxed application's user-selected read/write access. `XCUIApplication.open(_:)` on a file copied into the runner's sandbox previously produced the visible `Locked` status. Creating a copy inside the main application container through a new Debug data-loading hook is an alternative if the system-panel opening experiment demonstrates that access still cannot be obtained. First verify the chosen Open-panel approach using the actual application and examine the document's writability and title-bar status. If it is unsuccessful, diagnose the underlying access failure before adopting a different approach.

Treat the temporary directory as scenario-owned state and clean it up after its document is closed, including failed capture paths. The original bundle fixtures are read-only sources for preparation.

### Define the visual capture profile

Use the existing explicit 580 × 580 point window sizing, the plan's English locale, and the XCTest appearance selection. Save the original device appearance and restore it during cleanup, including failed captures.

For screenshots on a personal Mac, use a neutral visual environment with the system's wallpaper tinting disabled in the documented capture profile. This setting affects window colors independently of the ordinary background behind a window. Verify material rendering with contrasting wallpapers before deciding whether a backing window is necessary. For behind-window effects that remain dependent on the surrounding desktop, implement a capture-scoped opaque neutral backing window immediately behind the document. Reuse the existing Debug test setup and add backing behavior only for promotional captures. A backing window is a separate, non-key window, never an attached child, so native capture selects the actual document and its picker sheets. Its lifecycle is tied to the promotional document and excluded from document counting and normal test cleanup. This provides a constant color source for translucency while the personal wallpaper stays in place.

Keep the wallpaper-tint requirement explicit in capture setup documentation, rather than introducing private system-preference APIs or permanently modifying personal desktop settings. Byte-for-byte equality across different macOS versions, display scales, and accessibility display configurations is outside the capture profile. Validate visual consistency under the selected profile on the supported test Mac.

### Retain native PNG attachments under stable names

Reuse the existing `AppPage` capture methods and the five scene preparations. Native `screencapture` window mode captures the actual document and its attached picker sheets with the WindowServer shadow. Window selection relies on the target process and document frame so a picker or neutral background cannot be accidentally selected instead of the document. Validate each prepared state, document frame and appearance, and check PNG decoding, alpha, and shadow presence before or while attaching it with `.keepAlways`.

Use the existing attachment names `Plan-light`, `Plan-dark`, `ColorPicker-dark`, `IconPicker-dark`, and `Focus-dark`. XCTest owns the result-bundle lifecycle and supplies manual viewing and export. The shared scheme carries test-plan references only for this workflow.

## Risks / Trade-offs

- **System dialog variation** → Reuse the `open-panel` query, wait for the Go to Folder and Open interactions, and give opening failures a clear diagnostic. Validate the first approach with an actual UI test.
- **File remains locked** → Check copied file attributes, parent-directory access, and the resulting document's editable state. Review the alternative application-owned temporary copy if the Open-panel experiment fails.
- **Wallpaper-derived tint survives a neutral backing window** → Document the capture-profile tint setting and verify using contrasting desktop backgrounds. Inspect native material rendering before adding additional backing behavior.
- **Backing window interferes with capture or cleanup** → Keep it non-key, separate from the captured document, and bound to the screenshot scenario lifecycle. Select the intended document explicitly.
- **Screen Recording authorization is missing** → Fail the capture with a diagnostic in the result bundle. The separate test plan confines this dependency to promotional runs.
- **Test failure leaves a document, picker, or altered appearance behind** → Use the existing cleanup paths with scenario-owned temporary files and guaranteed appearance restoration.
