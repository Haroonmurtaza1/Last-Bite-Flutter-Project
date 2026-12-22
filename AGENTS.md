# OpenCode instructions for LastBite

Read `docs/PRODUCT.md`, `docs/ARCHITECTURE.md`, `docs/DESIGN.md`, `docs/TASKS.md`, and `docs/TESTING.md` before coding. Follow `docs/TASKS.md` in order. Android is the first demo target; Firebase Spark is a hard constraint.

Use the typed services for stock changes. Do not add direct Firestore slot writes to widgets or change document names/fields without updating architecture, rules and tests together. Do not add Cloud Functions, Cloud Storage, paid maps, payments, automatic push alerts or offline claims. Never put service account credentials in source.

Keep screens usable at 360 dp, use the design tokens and plain action labels, and provide loading, empty and error states. Confirm each task with `flutter analyze`, `flutter test` and the relevant manual flow. If Firebase is unconfigured, keep the setup screen working.

When you finish a task, record changed files, commands and outcomes, unresolved issues, and the next task. Do not claim the app is complete until the three-role demo passes.
