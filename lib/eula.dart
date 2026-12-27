import 'package:material_ui/material_ui.dart';

import 'appearance.dart';

const eulaUpdated = '2026-12-28';

const eulaSections = <({String title, String body})>[
  (
    title: '1. License Grant',
    body:
        'PocketLedger is licensed, not sold. Subject to this agreement, you '
        'are granted a limited, revocable, personal, non-exclusive, '
        'non-transferable, non-commercial license to install and use the '
        'compiled app on devices you own or control.',
  ),
  (
    title: '2. Restrictions',
    body:
        'You may not use PocketLedger for commercial purposes, redistribute '
        'or republish builds, remove legal notices, or use the app unlawfully. '
        'Source code inspection rights are governed separately by the '
        'repository LICENSE (public review only; commercial use is prohibited).',
  ),
  (
    title: '3. Offline Storage & Data Responsibility',
    body:
        'All accounts, transactions, and settings are stored strictly on your '
        'device with no cloud sync or automatic OS backup. Uninstalling the '
        'app, clearing storage, or losing your device permanently erases your '
        'local ledger. CSV and PDF statements are for reporting only and '
        'cannot be imported as backups.',
  ),
  (
    title: '4. Receipt & Payslip OCR Accuracy',
    body:
        'On-device OCR is provided for convenience and may misread amounts, '
        'dates, currencies, merchant names, or categories. Always review and '
        'verify extracted fields before confirming a transaction.',
  ),
  (
    title: '5. Not Financial or Tax Advice',
    body:
        'PocketLedger is a personal record-keeping utility only and does not '
        'provide financial, investment, tax, legal, or accounting advice.',
  ),
  (
    title: '6. Privacy & Permissions',
    body:
        'PocketLedger uses no bank credentials, banking APIs, or remote '
        'tracking. Camera and photo library permissions are used strictly for '
        'on-device receipt and payslip scanning.',
  ),
  (
    title: '7. Third-Party Software',
    body:
        'Bundled open-source packages remain governed by their respective '
        'licenses, viewable under Settings → Third-party licenses.',
  ),
  (
    title: '8. Warranty Disclaimer & Liability',
    body:
        'PocketLedger is provided "AS IS", without warranty of any kind. To '
        'the maximum extent permitted by law, the developer is not liable for '
        'any data loss, financial discrepancies, or indirect damages arising '
        'from use of the app.',
  ),
  (
    title: '9. Termination',
    body:
        'Your rights under this agreement end automatically if you breach '
        'these terms, in which case you must stop using and uninstall the app.',
  ),
];

class EulaPage extends StatelessWidget {
  const EulaPage({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('End User License Agreement')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'PocketLedger EULA · Updated $eulaUpdated',
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Material(
                    color: scheme.panel,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(color: scheme.outlineVariant),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final (i, section) in eulaSections.indexed) ...[
                            if (i > 0) const SizedBox(height: 18),
                            Text(
                              section.title,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              section.body,
                              style: TextStyle(
                                height: 1.45,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
