# promo/screenshots Specification

## Purpose

Provide a reproducible macOS UI-testing workflow that captures native application windows as source images for future promotional materials.

## Requirements

### Requirement: Independent promotional screenshot execution
The macOS UI test target SHALL provide a dedicated promotional screenshot suite that can be run independently through the `PromoScreenshots` test plan.

#### Scenario: Run promotional screenshots
- **WHEN** a developer runs the `PromoScreenshots` test plan
- **THEN** the plan executes the five promotional screenshot scenarios in `PromoScreenshotTests`
- **AND THEN** each scenario prepares its own capture state

#### Scenario: Run ordinary application tests
- **WHEN** a developer runs the ordinary macOS test plan
- **THEN** the promotional screenshot scenarios are excluded from that execution

### Requirement: Editable and isolated sample documents
Each promotional screenshot scenario SHALL use a writable, disposable copy of a bundled `.nlist` fixture and open it through the standard macOS Open dialog. The original fixture and the developer's documents SHALL be protected from changes made during capture.

#### Scenario: Open a promotional fixture
- **WHEN** a scenario prepares its sample document
- **THEN** the application opens an editable copy using its normal document-opening interface
- **AND THEN** the document window is ready for capture without the `Locked` status

#### Scenario: Complete or fail a capture
- **WHEN** a promotional screenshot scenario finishes successfully or fails
- **THEN** its temporary document and associated windows are cleaned up
- **AND THEN** the bundled fixture retains its original content

### Requirement: Reproducible native window capture
Promotional screenshots SHALL use a 580 × 580 point document window, an explicitly selected system appearance, English UI localization, and a consistent visual capture profile for backdrop-dependent materials. Captures SHALL contain the actual application interface, attached sheets when present, system framing and shadows, and transparent pixels outside the captured windows and their shadows.

#### Scenario: Capture a standard document window
- **WHEN** a scenario captures a prepared document window
- **THEN** the resulting image is a PNG at the window's native pixel resolution with its system shadow and transparent surroundings

#### Scenario: Capture a document with an appearance picker
- **WHEN** an icon or color picker is presented as an attached sheet
- **THEN** the image contains the 580 × 580 point document window together with its picker and framing effects

#### Scenario: Capture on a personal Mac
- **WHEN** the developer uses the documented neutral capture profile with a different desktop wallpaper or other windows behind the application
- **THEN** the captured application's backdrop-dependent materials have a consistent appearance
- **AND THEN** the PNG contains the target document window and its attached sheets only
- **AND THEN** the developer's wallpaper and effective appearance are restored or preserved when the scenario finishes

#### Scenario: Capture cannot be completed
- **WHEN** the target window, expected document state, required appearance, or native PNG capture is unavailable
- **THEN** the scenario reports the failure and its cause in the test result

### Requirement: Promotional screenshot scenarios
The promotional screenshot suite SHALL produce the following five independently named window images from the bundled sample documents.

#### Scenario: Display a hierarchical plan in light appearance
- **WHEN** the light plan scenario runs
- **THEN** the document displays the `Plan` sample with `Self-care` and `Home & Health` collapsed in light appearance
- **AND THEN** the screenshot attachment is named `Plan-light`

#### Scenario: Display a hierarchical plan in dark appearance
- **WHEN** the dark plan scenario runs
- **THEN** the document displays the same plan and collapsed branches in dark appearance
- **AND THEN** the screenshot attachment is named `Plan-dark`

#### Scenario: Display the color picker in dark appearance
- **WHEN** the color-picker scenario runs
- **THEN** the dark plan window displays its color-picker sheet without selecting a color
- **AND THEN** the screenshot attachment is named `ColorPicker-dark`

#### Scenario: Display the icon picker in dark appearance
- **WHEN** the icon-picker scenario runs
- **THEN** the dark plan window displays its icon-picker sheet without selecting an icon
- **AND THEN** the screenshot attachment is named `IconPicker-dark`

#### Scenario: Display a focused nested list and its navigation path
- **WHEN** the focus scenario runs
- **THEN** the dark document displays the eight sample tasks within `Quick cleaning`, including nested groups, colored icons, and completed items
- **AND THEN** the bottom path control displays `Document › Home & Health › Quick cleaning`
- **AND THEN** the screenshot attachment is named `Focus-dark`

### Requirement: Retained raw screenshot artifacts
Each successful promotional screenshot scenario SHALL retain its named PNG as an XCTest attachment in the test result bundle. The result bundle SHALL be sufficient for independently retrieving the source images, without a project-specific export destination or additional post-processing.

#### Scenario: Retrieve completed scenario captures
- **WHEN** the promotional screenshot test plan finishes successfully
- **THEN** its XCTest result bundle contains all five named native PNG attachments with persistent attachment lifetime
- **AND THEN** the attachments are available for inspection and manual export from Xcode
