# OpenCode work queue

Read `AGENTS.md`, `docs/PRODUCT.md`, `docs/ARCHITECTURE.md`, `docs/DESIGN.md` and `docs/TESTING.md` before coding. Preserve the Firestore contract and core service behavior.

## Codex core delivered

- [x] Android Flutter scaffold, dependencies and Firebase setup guard.
- [x] Auth/profile, shop, offer, claim, donation and pickup services.
- [x] Firestore rules and indexes, design direction and handoff specification.
- [x] Firebase emulator rule tests, including competing claims and batch creation.

## OpenCode implementation order

1. [x] Complete sign-in, sign-up, role routing, profile and charity waiting screens. Approved charity reaches donations; unapproved charity cannot claim.
2. [x] Customer offer list/detail, reservation and QR display using `ClaimService`. QR appears only after a successful online claim; sold-out state offers a refresh.
3. [x] Shop profile, new offer, live slot counts, manual donation and QR scanner using the core services. A second scan is rejected.
4. [x] Charity offers, claim and history using the same slot model. Charity cannot claim a paid slot.
5. [x] Map/list switch, approximate distance, food/price/distance filters, favourites, local reminders and simple collected-slot dashboard. Permission denial leaves a working list.
6. [ ] Apply `docs/DESIGN.md`, dark mode and accessible text sizes; run the full demo and tests in `docs/TESTING.md`. (Theme tokens, light/dark mode and text-scale-friendly layouts are implemented in code; manual end-to-end Android three-role demo, live device 360 dp/large-text/theme inspection, and offline/slow-network device verification remain unverified.)
7. [ ] Verify city matching, draggable shop pin, Google Maps links, required bag photos and the visual refresh on Android. Automated checks and the local seed are recorded in the project report.

After each task, report changed files, checks run and remaining work. Never silently replace a failed core operation with a mock or client-side stock counter.
