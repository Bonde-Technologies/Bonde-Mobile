import 'dart:io';
import 'package:flutter/services.dart';
Future<void> loadFallbackFont() async {
 await (FontLoader('Roboto')..addFont(Future.value(ByteData.sublistView(File('/home/pappy-coder/snap/flutter/common/flutter/engine/src/flutter/txt/third_party/fonts/Roboto-Regular.ttf').readAsBytesSync())))).load();
}
