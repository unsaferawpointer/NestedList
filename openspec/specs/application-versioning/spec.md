# application-versioning Specification

## Purpose

Defines the public release version of NestedList consistently across iOS, iPadOS, and macOS and identifies the application release that introduces the version 3 document format.

## Requirements

### Requirement: Unified application version 3.0.0

The iOS, iPadOS, and macOS applications SHALL identify the release introducing the version 3 `.nlist` format as application version `3.0.0`. Both development and release builds SHALL expose the same public application version through their application bundle metadata.

#### Scenario: Inspect the application version
- **WHEN** the installed application version is retrieved on iOS, iPadOS, or macOS
- **THEN** the public version is `3.0.0`

#### Scenario: Upgrade from a previous application version
- **WHEN** a user has previously completed onboarding in an application version below `3.0.0` and launches version `3.0.0`
- **THEN** the current onboarding becomes eligible for presentation under the existing onboarding version rules

#### Scenario: Report the application version in analytics
- **WHEN** the application includes its version in existing analytics environment metadata
- **THEN** the reported application version is `3.0.0`
