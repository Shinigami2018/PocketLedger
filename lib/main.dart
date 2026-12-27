import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart';

import 'ledger.dart';
import 'store.dart';
import 'dashboard.dart';
import 'appearance.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final root = await getApplicationSupportDirectory();
    final directory = await Directory(path.join(root.path, 'ledger'))
        .create(recursive: true);
    final ledger = Ledger(sqlite3.open(path.join(directory.path, 'pocket.db')));
    runApp(
      ProviderScope(
        overrides: [databaseProvider.overrideWithValue(ledger)],
        child: const PocketLedger(),
      ),
    );
  } catch (_) {
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: SafeArea(
            child: Center(
              child: Text(
                'Could not open your ledger. Check storage and restart PocketLedger.',
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PocketLedger extends ConsumerWidget {
  const PocketLedger({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(appearanceProvider);
    return MaterialApp(
      title: 'PocketLedger',
      debugShowCheckedModeBanner: false,
      theme: ledgerTheme(appearance.accent, Brightness.light),
      darkTheme: ledgerTheme(appearance.accent, Brightness.dark),
      themeMode: appearance.dark ? ThemeMode.dark : ThemeMode.light,
      home: const Dashboard(),
    );
  }
}
