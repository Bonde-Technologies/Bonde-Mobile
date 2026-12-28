import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';

Future<Uint8List> avatarFixtureBytes() async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder);
  canvas.drawRect(
    const ui.Rect.fromLTWH(0, 0, 120, 80),
    ui.Paint()..color = const ui.Color(0xFF2563EB),
  );
  canvas.drawRect(
    const ui.Rect.fromLTWH(0, 0, 40, 80),
    ui.Paint()..color = const ui.Color(0xFFFF7B24),
  );
  canvas.drawCircle(
    const ui.Offset(85, 40),
    22,
    ui.Paint()..color = const ui.Color(0xFF65D9C1),
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(120, 80);
  picture.dispose();
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return data!.buffer.asUint8List();
}

Future<XFile> avatarFixture() async => XFile.fromData(
  await avatarFixtureBytes(),
  path: '/tmp/synthetic-photo.png',
  name: 'synthetic-photo.png',
  mimeType: 'image/png',
);
Future<void> flushAvatar(WidgetTester t) async {
  for (var n = 0; n < 12; n++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await t.pump(const Duration(milliseconds: 50));
  }
  expect(t.takeException(), isNull);
}

Future<void> primeAvatar(WidgetTester t, String url, Uint8List bytes) async {
  final image = (await t.runAsync(() async {
    final codec = await ui.instantiateImageCodec(bytes);
    final value = (await codec.getNextFrame()).image;
    codec.dispose();
    return value;
  }))!;
  final provider = CachedNetworkImageProvider(url);
  final key = await provider.obtainKey(ImageConfiguration.empty);
  PaintingBinding.instance.imageCache.putIfAbsent(
    key,
    () => OneFrameImageStreamCompleter(Future.value(ImageInfo(image: image))),
  );
}
