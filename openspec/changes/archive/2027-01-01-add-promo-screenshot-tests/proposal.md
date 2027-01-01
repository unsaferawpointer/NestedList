## Why

Creating App Store promotional imagery requires reproducible captures of the actual macOS interface. The existing screenshot scenarios need an independent execution path, editable sample documents, and consistent visual conditions so the resulting images are suitable as source material for future promotional layouts.

## What Changes

- Organize promotional captures in `PromoScreenshotTests` and a dedicated `PromoScreenshots` test plan within the macOS UI test target.
- Open disposable copies of bundled sample documents as editable documents through the standard macOS Open dialog, eliminating the `Locked` status in captures.
- Capture the following native window states with a 580 × 580 point document window: the list in light and dark appearances, the color and icon pickers in dark appearance, and the focused nested list with its path control in dark appearance.
- Establish reproducible capture conditions for appearance, sample content, backdrop-dependent materials, and window geometry so the screenshots are suitable for use on a personal Mac.
- Keep the five original PNG captures in the XCTest result bundle with stable attachment names. Export and promotional composition belong to subsequent workflows outside this change.

## Capabilities

### New Capabilities

- `promo/screenshots`: Independent generation of native, reproducible application-window screenshots for promotional source assets.

### Modified Capabilities

None.

## Impact

- Affected platform is macOS. The capability lives in the existing macOS UI test target and uses XCTest, AppKit window capture, and test fixture documents.
- The existing `.nlist` format is used for sample documents. Persisted-data operations are limited to disposable copies prepared for the tests.
- Test support includes the existing Debug window configuration and accessibility identifiers. Release functionality and the application interface requirements are outside the scope of this change.
