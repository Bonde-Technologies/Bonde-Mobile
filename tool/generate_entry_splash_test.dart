import 'dart:io';
import 'dart:ui' as ui;
import 'package:bonde/features/onboarding/presentation/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('render native gradient from the Flutter splash token', (
    t,
  ) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final k = GlobalKey();
    await t.pumpWidget(
      RepaintBoundary(
        key: k,
        child: const Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox.expand(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: SplashScreen.backgroundGradient,
              ),
            ),
          ),
        ),
      ),
    );
    final b = k.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await t.runAsync(() async {
      final i = await b.toImage(pixelRatio: 1);
      final data = await i.toByteData(format: ui.ImageByteFormat.png);
      File(
        'assets/images/background/splash-gradient.png',
      ).writeAsBytesSync(data!.buffer.asUint8List());
      i.dispose();
    });
  });
}
