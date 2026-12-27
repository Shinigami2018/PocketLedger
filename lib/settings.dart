import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'appearance.dart';
import 'eula.dart';

class SettingsButton extends StatelessWidget {
  const SettingsButton({super.key});
  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Settings',
    icon: const Icon(Icons.settings_outlined),
    onPressed: () => Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
    ),
  );
}

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(appearanceProvider);
    final scheme = Theme.of(context).colorScheme;
    const heading = TextStyle(
      fontSize: 20,
      fontWeight: FontWeight.w700,
      letterSpacing: -.4,
    );
    void apply({Accent? accent, bool? dark}) {
      try {
        ref
            .read(appearanceProvider.notifier)
            .update(accent: accent, dark: dark);
      } catch (_) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not save appearance. Please try again.'),
          ),
        );
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Appearance', style: heading),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      for (final dark in [false, true]) ...[
                        if (dark) const SizedBox(width: 12),
                        Expanded(
                          child: _ModeOption(
                            dark: dark,
                            accent: current.accent,
                            selected: current.dark == dark,
                            onTap: () => apply(dark: dark),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 32),
                  const Text('Theme color', style: heading),
                  const SizedBox(height: 16),
                  LayoutBuilder(
                    builder: (context, box) {
                      final columns =
                          box.maxWidth < 300 ||
                              MediaQuery.textScalerOf(context).scale(14) > 20
                          ? 2
                          : 3;
                      return Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          for (final accent in Accent.values)
                            SizedBox(
                              width:
                                  (box.maxWidth - 10 * (columns - 1)) / columns,
                              child: _Option(
                                selected: accent == current.accent,
                                onTap: () => apply(accent: accent),
                                child: Column(
                                  children: [
                                    CircleAvatar(
                                      radius: 20,
                                      backgroundColor: accent.seed,
                                      child: current.accent == accent
                                          ? const Icon(
                                              Icons.check_rounded,
                                              color: Colors.white,
                                            )
                                          : null,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      accent.label,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Changes are saved on this device. Your account colors stay the same.',
                    style: TextStyle(color: scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 32),
                  const Text('Legal', style: heading),
                  const SizedBox(height: 16),
                  Material(
                    color: scheme.panel,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(color: scheme.outlineVariant),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        ListTile(
                          leading: Icon(
                            Icons.gavel_outlined,
                            color: scheme.primary,
                          ),
                          title: const Text(
                            'End User License Agreement',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: const Text(
                            'Terms of use and offline data notice',
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => const EulaPage(),
                            ),
                          ),
                        ),
                        Divider(
                          height: 1,
                          indent: 56,
                          endIndent: 16,
                          color: scheme.outlineVariant,
                        ),
                        ListTile(
                          leading: Icon(
                            Icons.description_outlined,
                            color: scheme.primary,
                          ),
                          title: const Text(
                            'Third-party licenses',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: const Text(
                            'Open-source notices for bundled packages',
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () => showLicensePage(
                            context: context,
                            applicationName: 'PocketLedger',
                            applicationIcon: const Padding(
                              padding: EdgeInsets.only(bottom: 12),
                              child: AppLogo(size: 56),
                            ),
                            applicationLegalese:
                                '© 2026 Sameen Abrar. All rights reserved.\n'
                                'Source code is available for public review only; '
                                'commercial use is prohibited.',
                          ),
                        ),
                      ],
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

class _Option extends StatelessWidget {
  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  const _Option({
    required this.selected,
    required this.onTap,
    required this.child,
  });
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: scheme.panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            width: selected ? 2 : 1,
            color: selected ? scheme.primary : scheme.outlineVariant,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: const EdgeInsets.all(14), child: child),
        ),
      ),
    );
  }
}

class _ModeOption extends StatelessWidget {
  final bool dark, selected;
  final Accent accent;
  final VoidCallback onTap;
  const _ModeOption({
    required this.dark,
    required this.accent,
    required this.selected,
    required this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final ink = dark ? Colors.white : Colors.black;
    Widget bar(double factor, double height, Color color) =>
        FractionallySizedBox(
          widthFactor: factor,
          child: Container(
            height: height,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        );
    return _Option(
      selected: selected,
      onTap: onTap,
      child: Column(
        children: [
          ExcludeSemantics(
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: dark ? const Color(0xff181d21) : const Color(0xfff2f3f4),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  bar(.46, 5, ink.withValues(alpha: .55)),
                  const SizedBox(height: 8),
                  bar(1, 28, accent.seed),
                  const SizedBox(height: 8),
                  bar(.8, 5, ink.withValues(alpha: .24)),
                  const SizedBox(height: 6),
                  bar(.6, 5, ink.withValues(alpha: .24)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                dark ? Icons.dark_mode_outlined : Icons.light_mode_outlined,
                size: 18,
                color: selected ? scheme.primary : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  dark ? 'Dark' : 'Light',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
