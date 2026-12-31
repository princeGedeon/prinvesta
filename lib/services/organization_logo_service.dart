import 'dart:convert';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';

class OrganizationLogoService {
  Future<String?> pick() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['png', 'jpg', 'jpeg'],
    );
    if (file == null) return null;
    final size = await file.length();
    if (size == null || size > 2 * 1024 * 1024) {
      throw const FormatException('Logo PNG ou JPEG de 2 Mo maximum.');
    }
    final bytes = await file.readAsBytes();
    final png =
        bytes.length > 8 &&
        bytes[0] == 137 &&
        bytes[1] == 80 &&
        bytes[2] == 78 &&
        bytes[3] == 71;
    final jpeg =
        bytes.length > 3 &&
        bytes[0] == 255 &&
        bytes[1] == 216 &&
        bytes[2] == 255;
    if (!png && !jpeg) {
      throw const FormatException('Le logo doit être une image PNG ou JPEG.');
    }
    final codec = await ui.instantiateImageCodec(
      bytes,
      targetWidth: 256,
      targetHeight: 256,
      allowUpscaling: false,
    );
    try {
      final frame = await codec.getNextFrame();
      try {
        final output = await frame.image.toByteData(
          format: ui.ImageByteFormat.png,
        );
        if (output == null || output.lengthInBytes > 500000) {
          throw const FormatException('Logo trop volumineux.');
        }
        return base64Encode(output.buffer.asUint8List());
      } finally {
        frame.image.dispose();
      }
    } finally {
      codec.dispose();
    }
  }
}
