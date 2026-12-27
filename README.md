<div align="center">

<img src="assets/logo.png" alt="PocketLedger logo" width="96" height="96" />

# PocketLedger

**Your private, offline personal finance ledger — across banks, mobile wallets, and cash.**

No bank logins. No cloud tracking. No subscriptions. Everything stays strictly on your phone.

<p>
  <a href="https://github.com/Shinigami2018/PocketLedger/releases"><strong>Download Android APK</strong></a>
  &nbsp;·&nbsp;
  <a href="#screenshots">Screenshots</a>
  &nbsp;·&nbsp;
  <a href="#why-pocketledger">Why PocketLedger</a>
  &nbsp;·&nbsp;
  <a href="#privacy--trust">Privacy &amp; Trust</a>
  &nbsp;·&nbsp;
  <a href="EULA.md">EULA</a>
</p>

<p>
  <img src="https://img.shields.io/badge/Platform-Android%20%7C%20iOS-086551?style=flat-square" alt="Android and iOS" />
  <img src="https://img.shields.io/badge/Storage-100%25%20Offline%20SQLite-086551?style=flat-square" alt="100% Offline SQLite" />
  <img src="https://img.shields.io/badge/OCR-On--Device%20Only-086551?style=flat-square" alt="On-Device OCR" />
  <img src="https://img.shields.io/badge/License-Source--Available%20(Non--Commercial)-334155?style=flat-square" alt="Source-Available License" />
</p>

</div>

---

## Screenshots

<table align="center">
  <tr>
    <td align="center" width="25%">
      <img src="screenshots/dashboard.png" alt="Consolidated Dashboard" width="210" /><br />
      <strong>Unified Dashboard</strong><br />
      <sub>Live net worth, account cards &amp; recent activity</sub>
    </td>
    <td align="center" width="25%">
      <img src="screenshots/analytics.png" alt="Monthly Analytics and Rollover" width="210" /><br />
      <strong>Analytics &amp; Rollover</strong><br />
      <sub>Category breakdown, trends &amp; carry-forward</sub>
    </td>
    <td align="center" width="25%">
      <img src="screenshots/ocr_review.png" alt="On-Device Receipt OCR Review" width="210" /><br />
      <strong>On-Device Receipt OCR</strong><br />
      <sub>Confidence-checked slip review before saving</sub>
    </td>
    <td align="center" width="25%">
      <img src="screenshots/dashboard_dark.png" alt="Dark Mode Dashboard" width="210" /><br />
      <strong>Light &amp; Dark Themes</strong><br />
      <sub>6 accent palettes, saved locally on device</sub>
    </td>
  </tr>
</table>

---

## Why PocketLedger

Most finance apps ask for your bank password, sync your spending history to remote servers, or lock basic budgeting behind monthly fees. **PocketLedger** is built around **complete financial sovereignty** — giving you a fast, clean personal accountant that works anywhere, even in airplane mode.

### All your accounts in one place
Track unlimited **Bank accounts**, **Mobile Financial Services** (bKash, Nagad, Rocket), **Cash wallets**, **Savings**, and **Multi-currency** balances (`BDT`, `USD`, `EUR`, `GBP`, `INR`, `CAD`, `AUD`, `SGD`, `AED`) with independent currency totals and instant inter-account transfers.

### Scan receipts & payslips — privately on your phone
Snap a photo or choose a slip from your gallery. PocketLedger’s **on-device OCR** (Google ML Kit on Android, Apple Vision on iOS) reads the merchant, date, currency, line items, and total without uploading a single image to the internet.
- Built-in **85% confidence gate**: reliable totals pre-fill for one-tap review; blurry or uncertain figures stay blank for manual entry so bad scans never corrupt your ledger.
- **Nothing is saved automatically**: you always review, edit, pick the account, and confirm.

### Monthly insights & automatic rollover
- **Zero-effort carry-forward**: unspent funds (or deficits) roll seamlessly into next month’s opening balance — no manual month-end reset required.
- **Spending breakdown & 6-month trends**: interactive donut chart, top spending categories, itemized drill-downs, and month-over-month comparisons. Internal transfers between your own accounts never inflate your spending charts.

### Clean account ledgers & shareable statements
Open any account to search transactions, filter by custom date ranges, inspect running balances, and share **CSV** or **PDF** statements straight from your phone.
- **Revert vs. Delete**: made a typo? **Revert** undoes the entry and restores your balance. Want to tidy history without changing today’s real balance? **Delete** removes the record while preserving the exact balance adjustment.
- **Full Unicode CSV exports**: Bangla and international text are preserved cleanly in UTF-8 CSV (with automatic spreadsheet formula safety).

### Personalize the look
Switch anytime between **Light** and **Dark** mode with **6 curated accent colors** (Forest, Ocean, Violet, Rose, Clay, Slate) while keeping each account card’s own color and icon distinct.

---

## Privacy & Trust

Technical guarantees that directly protect your money and privacy:

| Guarantee | What it means for you |
| --- | --- |
| **100% Offline-First, Zero-Banking API** | No sign-in, no bank credentials, no analytics trackers, and no cloud sync. Your ledger stays inside local device storage with automatic OS cloud backups disabled. |
| **On-Device OCR** | Receipt and payslip text recognition runs locally on your phone’s processor — images never leave your device, and temporary picker caches are deleted immediately after reading. |
| **ACID-Atomic SQLite Storage** | Every transfer is stored as one atomic record updating both accounts together. Even if the app closes unexpectedly mid-write, your balances cannot go out of sync. |
| **Exact Integer Arithmetic** | Amounts are stored in exact minor units (cents/poisha) instead of floating-point decimals, eliminating rounding drift across months and statements. |
| **Publicly Auditable Code & Signed Releases** | The source code is open for public inspection so anyone can verify these privacy claims. Official Android APKs are cryptographically signed and shipped with **SHA-256 checksums** (`SHA256SUMS.txt`). |

> **Important data note:** Because PocketLedger has no cloud sync and disables OS cloud backup for privacy, uninstalling the app or resetting your device permanently erases your local ledger. Export CSV/PDF statements whenever you want copies for your records.

---

## Download

- **Android:** Download the latest signed APK from [**GitHub Releases**](https://github.com/Shinigami2018/PocketLedger/releases) (verify integrity with the attached `SHA256SUMS.txt`).
- **iOS:** Native Apple Vision OCR and iOS project files are included; iOS builds require macOS and Xcode.

---

## License & Legal

PocketLedger is **proprietary, source-available software**.
- **Source code:** Open for public review, privacy/security inspection, and personal educational reading. Commercial use, redistribution, and derivative works are prohibited without written permission. See [**LICENSE**](LICENSE).
- **Mobile app terms:** Use of the compiled app is governed by the [**End User License Agreement (EULA)**](EULA.md), also readable in-app under **Settings → Legal**.
- **Third-party packages:** Open-source notices for bundled libraries are included in-app under **Settings → Legal → Third-party licenses**.

---

<details>
<summary><strong>For code reviewers: building &amp; verifying from source</strong></summary>

Requires Flutter 3.50+ (Dart 3.14+). See [AGENTS.md](AGENTS.md) for architecture notes and verification history.

```sh
flutter pub get
flutter analyze
flutter test
dart run tool/benchmark.dart
flutter build apk --debug
```

</details>
