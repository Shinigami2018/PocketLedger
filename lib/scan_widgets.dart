import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'amount.dart';
import 'scanner.dart';

Future<ImageSource?> chooseSource(BuildContext context) =>
    showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [
            Text('Scan a slip', style: Theme.of(ctx).textTheme.titleLarge),
            const SizedBox(height: 8),
            const Text(
              'Choose a printed receipt or payslip. Text is read on this device. Check the details before saving.',
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );

class SlipPreview extends StatelessWidget {
  final Scan scan;
  const SlipPreview(this.scan, {super.key});

  Widget photo({bool thumbnail = false}) => Image.memory(
    scan.preview,
    cacheWidth: thumbnail ? 240 : null,
    fit: BoxFit.contain,
    errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
  );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final draft = scan.draft;
    final score = draft.confidence;
    final manual = draft.amount == null;
    final color = manual ? scheme.error : scheme.primary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              Semantics(
                label: 'Enlarge slip',
                button: true,
                child: InkWell(
                  onTap: () => showDialog<void>(
                    context: context,
                    builder: (ctx) => Dialog.fullscreen(
                      child: Scaffold(
                        appBar: AppBar(title: const Text('Slip preview')),
                        body: Center(
                          child: InteractiveViewer(maxScale: 6, child: photo()),
                        ),
                      ),
                    ),
                  ),
                  child: Stack(
                    alignment: Alignment.bottomRight,
                    children: [
                      SizedBox(
                        width: 76,
                        height: 102,
                        child: photo(thumbnail: true),
                      ),
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: scheme.primary,
                        child: Icon(
                          Icons.zoom_in,
                          size: 18,
                          color: scheme.onPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      score == null
                          ? 'Check manually'
                          : 'Amount confidence ${(score * 100).floor()}%',
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      manual
                          ? 'No reliable total. Enter the amount manually.'
                          : 'Check the total and account before confirming.',
                    ),
                    if (draft.currency != null)
                      Text('Detected currency  ${draft.currency}'),
                    if (draft.date == null)
                      const Text('No reliable date. Check today’s date below.'),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (draft.items.isNotEmpty)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text('Detected items (${draft.items.length})'),
            subtitle: const Text('For review only. One total is saved.'),
            children: [
              for (final item in draft.items)
                ListTile(
                  dense: true,
                  title: Text(item.label),
                  trailing: Text(displayAmount(item.amount)),
                ),
            ],
          ),
        const SizedBox(height: 12),
      ],
    );
  }
}
