import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:image_picker/image_picker.dart';

/// Decode once for review; export only the reviewed pixels, without EXIF data.
class AvatarImage {
  AvatarImage(this.image);
  final ui.Image image;
  static Future<AvatarImage> read(XFile file) async {
    if (!const [
      'png',
      'jpg',
      'jpeg',
      'webp',
    ].contains(file.name.split('.').last.toLowerCase())) {
      throw const FormatException('Choose a PNG, JPEG or WebP photo.');
    }
    if (await file.length() > 5 * 1024 * 1024) {
      throw const FormatException('Choose a photo smaller than 5 MB.');
    }
    final bytes = await file.readAsBytes();
    if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
      throw const FormatException('Choose a photo smaller than 5 MB.');
    }
    final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
    ui.ImageDescriptor? descriptor;
    ui.Codec? codec;
    try {
      descriptor = await ui.ImageDescriptor.encoded(buffer);
      if (descriptor.width * descriptor.height > 24000000) {
        throw const FormatException(
          'Choose a photo with at most 24 megapixels.',
        );
      }
      final ratio = math.min(
        1.0,
        1600 / math.max(descriptor.width, descriptor.height),
      );
      codec = await descriptor.instantiateCodec(
        targetWidth: math.max(1, (descriptor.width * ratio).round()),
        targetHeight: math.max(1, (descriptor.height * ratio).round()),
      );
      return AvatarImage((await codec.getNextFrame()).image);
    } on FormatException {
      rethrow;
    } catch (_) {
      throw const FormatException(
        'This photo could not be opened. Choose another photo.',
      );
    } finally {
      codec?.dispose();
      descriptor?.dispose();
      buffer.dispose();
    }
  }

  ui.Rect crop({double zoom = 1, double x = 0, double y = 0}) {
    final side = math.min(image.width, image.height) / zoom.clamp(1.0, 3.0);
    return ui.Rect.fromLTWH(
      (image.width - side) * (x.clamp(-1.0, 1.0) + 1) / 2,
      (image.height - side) * (y.clamp(-1.0, 1.0) + 1) / 2,
      side,
      side,
    );
  }

  Future<XFile> export({double zoom = 1, double x = 0, double y = 0}) async {
    final source = crop(zoom: zoom, x: x, y: y);
    final side = math.max(1, math.min(1024, source.width.floor()));
    final recorder = ui.PictureRecorder();
    final canvas = ui.Canvas(recorder);
    canvas.drawImageRect(
      image,
      source,
      ui.Rect.fromLTWH(0, 0, side.toDouble(), side.toDouble()),
      ui.Paint()..filterQuality = ui.FilterQuality.high,
    );
    final picture = recorder.endRecording();
    final output = await picture.toImage(side, side);
    picture.dispose();
    try {
      final data = await output.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) {
        throw const FormatException('Could not prepare this photo.');
      }
      return XFile.fromData(
        Uint8List.fromList(data.buffer.asUint8List()),
        path: 'avatar.png',
        name: 'avatar.png',
        mimeType: 'image/png',
      );
    } finally {
      output.dispose();
    }
  }

  void dispose() => image.dispose();
}

class AvatarCropPainter extends CustomPainter {
  AvatarCropPainter(this.photo, {this.zoom = 1, this.x = 0, this.y = 0});
  final AvatarImage photo;
  final double zoom, x, y;
  @override
  void paint(Canvas canvas, Size size) => canvas.drawImageRect(
    photo.image,
    photo.crop(zoom: zoom, x: x, y: y),
    Offset.zero & size,
    Paint()..filterQuality = FilterQuality.high,
  );
  @override
  bool shouldRepaint(AvatarCropPainter old) =>
      old.photo != photo || old.zoom != zoom || old.x != x || old.y != y;
}
