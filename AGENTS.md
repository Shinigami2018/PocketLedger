# PocketLedger shared project memory

Read this file before starting work. It is the source of truth for project status, decisions, ownership and handoffs across agents. Update it during each phase and before ending a work session.

The [PocketLedger SRS v1.0 (draft)](PocketLedger_SRS_Specification.pdf) defines the product requirements. Use sections 3–6 for details and section 7 for phase order. Record any user-approved changes here with the date and affected requirement IDs. If the code and this record disagree, verify the behavior and correct the status. Flag unresolved scope conflicts for the user.

## Current handoff

**Last updated 2026-12-28 · Phase 4 in progress**

- **Done** — FR-01 and FR-04 ledger implemented. FR-02 and FR-03 passed dashboard tests for totals, navigation, all three quick actions, cancellation, multi-currency handling, deleted entries, reversal and refresh. Visually inspected synthetic dashboard and sheet at 384 × 816 including simulated keyboard.
- **Appearance** — Settings available from dashboard and account list, including before the first account. Light and Dark modes plus six accent colors persist locally in schema v3. Default is Forest in Light mode. Account colors remain independent.
- **In progress** — Codex, 2026-12-28, FR-05. On-device OCR, camera/gallery selection, editable receipt and payslip drafts, persistence and tests in lib/, test/ and native configuration. Verify and deploy to the connected Samsung.
- **Licensing & branding** — Added proprietary source-available `LICENSE` (open for public review/audit only; commercial use, redistribution and derivative works prohibited), drafted `EULA.md`, generated the PocketLedger app logo (`assets/logo.png`, Android legacy + API 26 adaptive launcher icons, and all 15 iOS `AppIcon.appiconset` sizes), updated `README.md`, and wired `AppLogo`, **Settings → Legal → End User License Agreement** (`lib/eula.dart`), and **Third-party licenses** (`showLicensePage`) in `lib/settings.dart` with widget tests in `test/settings_test.dart`. Replace `[Your Name or Company]` (and `[contact@yourdomain.com]` in `EULA.md`) before publishing.
- **Release automation** — Wired `android/app/build.gradle.kts` to read gitignored `android/key.properties` when present (falling back to debug keys locally) and added `.github/workflows/release.yml` to run analysis, tests, signed APK build, SHA-256 checksums and GitHub Release publishing on `v*` tags once the four Android signing secrets are configured.
- **Android launch** — 2026-12-28, Phase 3 debug APK installed in place via USB on Samsung SM-G781B. Opened Analytics and confirmed month selection, rollover and category breakdown visible. No financial records edited.
- **Phase 3** — `lib/monthly_report.dart` and `lib/analytics.dart` implement per-currency carry-forward, six-month spending, rankings and itemized expenses. Four report tests cover reconciliation, leap day, year boundary, negative and empty months, deletion, backdating and repeat database reopening. Two widget tests cover month and currency navigation, charts, category expansion and details.
- **Phase 4 progress** — Android ML Kit read amounts, dates and categories on two synthetic slips on the Samsung. A receipt name below the confidence gate prompted an opt-in suggestion instead of automatic entry. Verify the suggestion on device. iOS uses Apple Vision and needs verification on macOS. Three widget tests passed for cancellation, manual fallback and corrected single-entry confirmation.
- **Next** — Verify confidence handling, cancellation, corrections and single-entry confirmation with synthetic slips. Remaining Phase 1 checks include on-device transaction and sharing smoke tests, latency and iOS verification.
- **Blockers** — This Windows host cannot build iOS.
- **Verification** — Flutter 3.50.1 on Windows. `flutter analyze --no-pub` clean, `flutter test --no-pub -r expanded` passed all 34 tests (including OCR, appearance, EULA and Third-party licenses tests), and `flutter build apk --debug --no-pub` succeeded with the new logo and Android adaptive icons.
- **Setup** — Run `flutter pub get` then `flutter run` with a phone or emulator. Android debug output is `build/app/outputs/flutter-apk/app-debug.apk`. Disabled incremental Kotlin compilation in `android/gradle.properties` after share_plus cache failures across Windows drives.
- **Known limitation** — The built-in PDF font has limited character coverage. The app directs users to UTF-8 CSV for unsupported text, including Bangla. Exports honor the date range and ignore the search term.
- **Host baseline** — `dart run tool/benchmark.dart` on Windows x64 / Dart 3.14.0, 1,000 seeded entries and 100 timed writes including account balances and source history. Median 10.582 ms, p95 11.685 ms, max 14.214 ms. Recheck on mobile before closing Phase 1.

## How every agent updates this file

1. **Before starting**, check the current files and active tasks. Add a line under **In progress** with your agent or session name, date, phase, requirement IDs, task and files or modules you own. Keep other agents' entries intact.
2. **During work**, record decisions and their reasons, new blockers and changes to the next target. Mark a phase in progress when its first task starts. Track partial completion by requirement so another agent can resume without repeating work.
3. **Before handing off**, reread this file and merge concurrent updates. Replace your active entry with a completion or a precise stopping point. Update the date, next action and verification results. Include failed or skipped checks and why. Keep credentials, real financial records and receipt images out of this log.
4. **At each phase boundary**, check the exit criteria below. Mark the phase complete only when verified. Append a dated phase history entry with changed paths or commit, checks run and outcomes, remaining gaps and the next target. Refresh the current handoff so it describes only the latest state.

## Roadmap and completion checks

The four phases follow the SRS. The checks below translate its requirements into handoff criteria. Account detail and export are grouped with the core ledger.

### Phase 1 — Core ledger · In progress

- **FR-01 / P0** — Scaffold mobile app, local database, state store and CRUD for accounts and transactions. Model Account, Transaction and Category per SRS section 4. Support unlimited accounts with name, type, opening balance, currency, color and icon.
- **FR-04 / P0** — Show opening and running balances, searchable and date-filtered activity, edits, deletion and account-specific CSV/PDF statements.
- **Verify** — Test persistence, income, expense, transfer, backdated edits and deletion. Simulate a failed transfer and verify neither balance changes. Reconcile both statement formats with the ledger. Measure write and recalculation latency on a named device.

### Phase 2 — Dashboard and quick actions · Complete

- **FR-02 / P0** — Show live aggregate balance, account carousel and recent activity with category and direction. Open the matching ledger from each account card.
- **FR-03 / P0** — Provide one dashboard action for income, expense or transfer with source, destination for transfers, amount, category and notes.
- **Verify** — Save all three transaction types offline and check dashboard and ledger agreement. Cancel without writing. Confirm a same-currency transfer leaves total net worth unchanged.

### Phase 3 — Analytics and rollover · Complete

- **FR-06 / P0** — Add month selection, category percentages, donut and bar charts, top five expenses by category, itemized drill-down and month-over-month trends.
- **FR-07 / P0** — Carry closing funds into the next month's opening balance automatically.
- **Verify** — Reconcile category totals against expenses excluding internal transfers. Test empty months, year boundaries and repeated reopening without duplicate rollover.

### Phase 4 — Receipt and payslip OCR · In progress

- **FR-05 / P1** — Support camera and gallery input. Extract vendor, total, date and suggested category into an editable draft with image preview, confidence and account selection.
- **Verify** — Test above, at and below 85% confidence. Offer manual entry below threshold. Confirm cancellation writes nothing and explicit confirmation creates exactly one transaction.

### Unscheduled backlog

- **FR-08 / P2** — Custom categories and tags, color editing, optional monthly limits and threshold alerts. The SRS assigns no phase. Basic categories are needed earlier for transactions and analytics.

## Rules across phases

- Keep financial data on device and core flows usable offline. No bank credentials, banking APIs or scraping. Exports and optional encrypted backups must be user-triggered. Use on-device OCR under the current privacy requirements.
- Store each transfer as one transaction and update both accounts atomically. Keep balances consistent through edits, deletion and interrupted writes. Target under 50 ms for transaction writes and balance recalculation.
- Use synthetic financial data in tests. Record reproducible commands and observed results before marking work verified.

## Implementation decisions (2026-12-28)

- FR-02/03 totals derive from account balances including preserved effects of deleted entries. Display a separate total per currency. Read the ten most recent entries by transaction date and insertion order so each transfer appears once. Reuse the existing entry form in the dashboard sheet with all sources available and same-currency destinations only.
- Flutter and Dart for Android and iOS, Riverpod for shared state and SQLite via sqlite3 for offline storage. The installed Flutter SDK supports widget testing and the same SQLite API runs in host tests and on mobile.
- Store integer minor units and reject excess precision. Start with two-decimal currencies including BDT and USD. Keep balances per currency and disallow cross-currency transfers pending an exchange-rate policy.
- FR-01/04 user clarification on 2026-12-28 supersedes the original deletion behavior. Delete entry removes the record from both histories and preserves balances via SQLite schema v2 signed adjustments keyed by account, date and sequence. Include adjustments in statements and rollover, exclude them from spending. Revert entry removes the saved movement and undoes its effect. Neither action can recover previously deleted entries.
- Delete account directly, even with history. Preserve the surviving side of each transfer as income or expense tagged Transfer. Exclude that category as well as transfer rows from future income and spending analytics. Currency remains locked with history or adjustments.

- FR-06/07 use local calendar months and stored transaction dates without time zone conversion. Each period includes its first day and ends before the next month's first day. Match existing statements by treating undated account opening amounts as the baseline. Compute rollover per currency from opening amounts, earlier movements and preserved adjustments, including negative balances. No reset, background job or extra transaction. Backdated changes flow through every later month. Exclude transfers and preserved adjustments from income and expense charts.
- Licensing (2026-12-28): Adopted a proprietary source-available `LICENSE` permitting public code inspection/review and personal educational reading while prohibiting commercial use, redistribution and derivative works without written permission. Switched `SettingsPage` from `ListView` to `SingleChildScrollView` + `Column` so all static settings and the new **Legal → Third-party licenses** tile remain reachable on compact viewports (`320 × 620`).

## Phase history

| Date | Milestone | Evidence and outcome | Next target |
| --- | --- | --- | --- |
| 2026-12-28 | Planning baseline | Reviewed SRS pages 1–4 and inspected the workspace. Created `AGENTS.md`. No implementation verified. | Phase 1 stack selection and ledger scaffold |
| 2026-12-28 | Phase 1 implementation checkpoint | `lib/`, `test/`, `tool/benchmark.dart`, Android and iOS scaffold. Eight passing tests including rollback, restart, backdated changes and incoming transfer edits. Android debug APK built. | Mobile verification pending |
| 2026-12-28 | FR-01/04 deletion and reversal | Updated ledger, statements and editors. 11 tests passed, analysis clean, debug APK rebuilt and launched over USB. | Test revised flow on synthetic mobile accounts |
| 2026-12-28 | Phase 2 complete, FR-02/03 | `lib/dashboard.dart`, `lib/main.dart`, `lib/editors.dart`, `lib/ledger.dart`, `lib/store.dart`, `test/dashboard_test.dart` and README. All 16 tests passed. In the offline widget test a BDT 10.50 transfer left the total at BDT 1,084.75. Verified the dashboard and quick action on Samsung after USB installation. | Phase 3 analytics and rollover. Phase 1 device checks remain open. |
| 2026-12-28 | Appearance settings | Added `lib/appearance.dart`, `lib/settings.dart` and `test/settings_test.dart`. Themed existing screens and added SQLite preference storage. All 18 tests passed. Installed and launched on Samsung. | Phase 3 analytics and rollover |
| 2026-12-28 | Phase 3 complete, FR-06/07 | Added monthly reports, Analytics screen, shared amount formatting and dashboard navigation. Updated README. All 24 tests passed including `test/monthly_report_test.dart` and `test/analytics_test.dart`. Verified report launch on Samsung over USB. | Phase 4 OCR and review |
