## Why

The upcoming release is still identified as 2.4.0 even though it writes the incompatible version 3 `.nlist` format and introduces mirrors, focus navigation, redesigned list rows, and animated onboarding. A 3.0.0 release communicates the compatibility boundary and the scale of these changes consistently across iPhone, iPad, and Mac.

## What Changes

- Set the application version to `3.0.0` on iOS, iPadOS, and macOS for both Debug and Release builds.
- Recognize the existing **BREAKING** document format transition in the major application version. Documents saved by this release require a v3-capable reader, including documents without mirrors.
- Verify the new application version is exposed through existing bundle metadata, onboarding eligibility, and analytics metadata.
- Preserve the existing ability to read supported v1 and v2 documents and save them in the v3 format.

## Capabilities

### New Capabilities

- `application-versioning` — The public application version for the major release across supported platforms.

### Modified Capabilities

None. Document format, onboarding, and analytics behavior are covered by existing requirements.

## Impact

- iOS/iPadOS and macOS application target build settings.
- Existing consumers of the application bundle version.
- Existing document compatibility with versions 1 and 2, and the inability of the released 2.x applications to open version 3 documents.
- Release communication should explain the document compatibility boundary before users update and save shared documents.
