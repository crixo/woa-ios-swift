---
name: implement-feature
description: Standard workflow to add, change or fix anything in the woa-ios-swift app. Use for every feature, update or bug fix, including its tests, documentation and scripts.
---

# Implement a feature

Follow the steps in order. Keep chat output short.

1. **Understand.** State the goal in one or two sentences. Ask only if something blocks you.
2. **Analyze.** Read the related code, `docs/<feature>.md`, tests and, for backend work, `backend-reference/`. Find what can be reused.
3. **Plan.** List the files to add or change. For more than about five files, confirm with the user first.
4. **Implement.** Make the smallest change that works. Follow `.github/instructions/`. Sync the Xcode project.
5. **Test.** Add or update happy-path tests.
6. **Document.** Create or update the feature document using [the template](./feature-doc-template.md). Update `README.md` links.
7. **Scripts.** Update `scripts/` if file names, schemes, targets, configuration or build steps changed.
8. **Verify.** Run the test script, then the build script. If they are missing, run `xcodebuild -list` to find the scheme and use `xcodebuild build` / `test` with an installed simulator. Fix failures you caused.

## Before finishing

- [ ] No duplicated code
- [ ] Code is in the right entity folder, named as in the OpenAPI paths
- [ ] No hard-coded UI text; every key has an Italian value
- [ ] No appearance literals outside `DesignSystem/`
- [ ] No unjustified `!` and no ignored errors
- [ ] Key operations logged, no sensitive data in logs
- [ ] `git status` shows no secrets or local files
- [ ] One non-private type per file, included in the right target

If a check could not run, say so. Never report it as passed.

## Related skills

- New screen or feature folder: `add-screen`
- New or changed backend call: `add-api-endpoint`
