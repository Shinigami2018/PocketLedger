import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'slip.dart';

typedef Scan = ({Uint8List preview, SlipDraft draft});
typedef ScanReader = Future<Scan?> Function(ImageSource source);
final scannerProvider = Provider<ScanReader>((_) => pickSlip);

Future<SlipDraft> recognizeFile(String path) async {
  const channel = MethodChannel('pocketledger/ocr');
  final lines = await channel.invokeListMethod<dynamic>('read', path);
  return parseSlip(orderedLines(lines ?? []));
}

Future<Scan?> pickSlip(ImageSource source) async {
  final image = await ImagePicker().pickImage(
    source: source,
    requestFullMetadata: false,
    maxWidth: 2200,
    maxHeight: 2600,
    imageQuality: 95,
  );
  if (image == null) return null;
  return readSlip(image);
}

Future<Scan> readSlip(XFile image) async {
  try {
    final preview = await image.readAsBytes();
    SlipDraft draft;
    try {
      draft = await recognizeFile(image.path);
    } on PlatformException {
      draft = parseSlip([]);
    } on MissingPluginException {
      draft = parseSlip([]);
    }
    return (preview: preview, draft: draft);
  } finally {
    // Only remove our picker cache copy, never the original in the gallery.
    try {
      final temp = await getTemporaryDirectory();
      final file = File(image.path);
      if (p.isWithin(temp.path, await file.resolveSymbolicLinks())) {
        await file.delete();
      }
    } on FileSystemException {
      // The system may already have evicted a temporary file.
    }
  }
}
