## 1. Application Version

- [x] 1.1 Set `MARKETING_VERSION` to `3.0.0` in the iOS application target's Debug and Release configurations, covering iPhone and iPad.
- [x] 1.2 Set `MARKETING_VERSION` to `3.0.0` in the macOS application target's Debug and Release configurations.

## 2. Verification

- [x] 2.1 Check the resolved application version in all four Xcode target configurations and confirm the build number and test-target version settings are preserved.
- [x] 2.2 Verify bundle-derived version reporting in `AppInfo` and the existing analytics metadata provider, and verify onboarding eligibility for an upgrade from 2.x using the existing platform version comparison and coordinator tests.
- [x] 2.3 Run the existing `JsonDataProviderTests` covering v1 and v2 reads, v3 mirror round trips, migration on save, and rejection of unsupported formats. Confirm the released 2.x reader rejects the v3 envelope by inspecting its version check in Git history.
