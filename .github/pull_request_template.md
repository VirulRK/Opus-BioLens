## Summary
- What feature or fix does this PR deliver?

## Pre-Merge Checklist
- [ ] All changes are strictly inside my owned `User Mobile App/lib/features/<feature>/` and `User Mobile App/test/features/<feature>/` folders
- [ ] Zero cross-feature imports (`lib/features/<other>/`)
- [ ] Zero hardcoded `Color(0x...)` or `fontFamily:` outside `lib/core/theme/`
- [ ] `dart format --output=none --set-exit-if-changed .` passes inside `User Mobile App`
- [ ] `flutter analyze --fatal-infos` passes inside `User Mobile App`
- [ ] `flutter test --reporter=expanded` passes inside `User Mobile App`
- [ ] Verified layout alignment on Android (20:10 / 20:9) and iOS (19.5:10 / 19.5:9)
