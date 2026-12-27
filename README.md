# PocketLedger

An offline mobile ledger for Android and iOS. See [AGENTS.md](AGENTS.md) for current work, decisions and verification status.

## Run locally

Use Flutter with Dart 3.14 or newer and an Android device or emulator. iOS builds require a Mac with Xcode. Development was tested with Flutter 3.50.1 and Dart 3.14.0 on Windows.

```sh
flutter pub get
flutter devices
flutter run
```

## Use the ledger

Open the gear icon on the dashboard or first-account screen to choose **Light** or **Dark** and one of six theme colors. Changes apply immediately and are saved on the device. Account colors remain independent.

1. Add an account with an opening balance. BDT is the default. Amounts accept up to two decimal places.
2. The dashboard shows one balance per currency. Swipe through accounts or select **View all**. The latest ten entries appear in date order with each transfer shown once. Pull down to refresh.
3. Tap **New entry** on the dashboard to record income, an expense or a transfer. Choose the source account and check the currency. Transfers require a different destination in the same currency. Close the sheet to discard a draft.
4. Tap a card to open that account or a recent entry to open its source ledger. Tap an entry in the ledger to edit, delete or revert it. Use **All dates** to set an inclusive date range. Search narrows the displayed entries while preserving their actual running balances.
5. Use the account menu to share a CSV or PDF statement. Exports include every entry in the selected period, regardless of the search term. CSV preserves Unicode. Use CSV if the built-in PDF font cannot represent the text.

**Delete entry** removes the record from history while keeping balances unchanged. For transfers this removes the record on both sides. Only the signed balance adjustment and its position in time remain, so visible transactions alone may no longer explain the balance. **Revert entry** removes the record and undoes the saved amount. Choose this for mistakes before deleting anything.

**Delete account** removes the account and its entries directly. Each surviving account keeps its side of any transfer in the Transfer category.

## Monthly analytics

Tap **Analytics** on the dashboard balance card. Choose a currency when the ledger has more than one. Use the arrows to move a month at a time, or tap the month name to jump to a month and year. Tap a category to see its expenses. The five largest categories appear first. Tap a bar in the six-month chart to open that month.

Reports use the dates entered in the ledger and local calendar months. The carry-forward amount is the next month's opening balance, including any deficit. The current month's figure changes as you record entries. No manual reset or rollover transaction is needed. Backdated edits update later months automatically.

Each currency starts from the undated opening balances of its existing accounts, as in account statements. Transfers between these accounts do not affect income or spending. Preserved effects of deleted entries and transfers involving a deleted account appear as net balance adjustments. These affect rollover but are excluded from spending charts.

The SQLite database lives in the app support folder. There is no sign-in or cloud sync. Uninstalling may erase local data. Statements are for reporting and cannot be imported as backups.

## Verify

```sh
flutter analyze
flutter test
dart run tool/benchmark.dart
flutter build apk --debug
```

The benchmark creates a disposable file-backed SQLite database with synthetic records. It times a transfer, both balances and the source history. It excludes rendering and platform sharing.

For a device smoke test, install the debug APK or run the app with Flutter. Use synthetic accounts with 100.00 and 0.00 opening balances. Transfer 25.55, restart offline and check for 74.45 and 25.55. Edit the incoming transfer, compare both statements, then revert the entry and verify that both opening balances return. Repeat with Delete entry and verify both balances stay at 74.45 and 25.55. Check the native share sheet with CSV and PDF separately.

## License

PocketLedger is proprietary, source-available software. The source code is open for public review and inspection only; commercial use, redistribution, and derivative works are prohibited without written permission. See [LICENSE](LICENSE) for source code terms and [EULA.md](EULA.md) for the End User License Agreement governing use of the mobile app. Both the EULA and third-party open-source notices are available in the app under **Settings → Legal**.
