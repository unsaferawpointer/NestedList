## Context

The iOS and macOS application targets each define `MARKETING_VERSION = 2.4.0` in their Debug and Release configurations. Xcode generates the application bundle's `CFBundleShortVersionString` from these settings. `AppInfo` and `SystemAnalyticsPayloadMetadataProvider` already consume that bundle value. Onboarding eligibility compares the current application version with the stored completion version.

The shared document format already uses major version 3 and migrates supported v1 and v2 content independently of the application bundle version.

## Goals / Non-Goals

**Goals:**

- Use the existing Xcode build settings and bundle version consumers across the two application targets.
- Verify the existing upgrade and document compatibility paths for the major release.

**Non-Goals:**

- A new document format migration or downgrade exporter.
- Changes to analytics schemas, onboarding scenarios, release automation, or App Store publication.
- A separate build-number increment.

## Decisions

### Application version source

Update the four application target `MARKETING_VERSION` values in `iOS/iOS.xcodeproj/project.pbxproj` and `macOS/macOS.xcodeproj/project.pbxproj` to `3.0.0`. This follows the earlier release version update in commit `3d06798` and the existing project configuration structure. The shared `AppInfo` and analytics metadata provider obtain the version from the application bundle.

The requested version change concerns the public version. Retain the current application build number (`311`) and the test-target version settings. Build numbering for distribution can be handled during normal release preparation.

### Compatibility and onboarding

Reuse the v3 read/write implementation and existing migration fixtures in `CoreModule`. Both platform coordinators already compare application versions, so a saved 2.x onboarding completion makes 3.0.0 eligible. Completing or skipping the existing onboarding records 3.0.0 through the current completion callback.

## Risks / Trade-offs

- An application configuration could still identify itself as 2.4.0. Verify the resolved marketing version for both configurations of both targets.
- Updating only one platform installation may make shared documents inaccessible on devices running the previous application version. Communicate the compatibility boundary and the need to update the application on each device that edits shared documents.

## Migration Plan

The existing document-format migration reads supported earlier documents and writes v3 on save. A rollback to a 2.x application requires a pre-migration copy of any document already saved in v3. For release communication, explain that files saved with 3.0.0 require the new application even when they contain only ordinary items.
