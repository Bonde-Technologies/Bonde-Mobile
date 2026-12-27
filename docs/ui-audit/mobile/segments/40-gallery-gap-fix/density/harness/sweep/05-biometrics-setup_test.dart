import '../../../../39-consolidated-final-mobile-fix/harness/sweep/capture_fonts.dart';
import 'package:bonde/core/services/biometric_service.dart';
import '../../../../10-biometrics-enrollment/harness/captures_test.dart' show PreviewService;
import '../../../../../../../../test/core/services/biometric_enrollment_recovery_test.dart' show RecoveryApi;
import '../../../../../../../../test/helpers/biometric_enrollment_fakes.dart' show testEnrollment;
import 'dart:io';
import 'dart:ui' as ui;
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/biometrics/presentation/enable_biometrics_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import '../../../../../entry_audit_test.dart' as fonts;
import '../../../../05-biometrics-setup/harness/enable_biometrics_screen_before.dart' as old;

class BothModalities extends PreviewService {
 @override Future<BiometricCapability> checkCapability() async => const BiometricCapability(modalities:{BiometricModality.face, BiometricModality.fingerprint});
}
final output = '${Directory.current.path}/docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/05-biometrics-setup';
Future<void> snap(WidgetTester t, GlobalKey key, String name) async {
  await t.runAsync(() async { await Future<void>.delayed(const Duration(milliseconds: 150)); });
  await t.pumpAndSettle();
  final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final i = await b.toImage(pixelRatio: 1);
    final bytes = await i.toByteData(format: ui.ImageByteFormat.png);
    File('$output/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    i.dispose();
  });
  expect(t.takeException(), isNull);
}
void main() { setUpAll(loadFallbackFont);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/05-biometrics-setup/after').createSync(recursive:true);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/05-biometrics-setup/before').createSync(recursive:true);
  const phase = String.fromEnvironment('PHASE', defaultValue: 'before');
  final sizes = [
    ('390x844', const Size(390,844),47.0,34.0,1.0),
    ('320x568', const Size(320,568),20.0,0.0,1.0),
    ('360x640-text150', const Size(360,640),24.0,24.0,1.5),
    ('414x896', const Size(414,896),44.0,34.0,1.0),
    ('430x932-text200', const Size(430,932),59.0,34.0,2.0),
    ('568x320-landscape', const Size(568,320),0.0,24.0,1.0),
    ('600x960-foldable', const Size(600,960),24.0,24.0,1.5),
    ('320x568-text200', const Size(320,568),20.0,0.0,2.0),
    ('844x390-notched', const Size(844,390),0.0,21.0,1.0),
    ('844x390-notched-text200', const Size(844,390),0.0,21.0,2.0),
  ];
  for (final size in sizes) {
    testWidgets('$phase setup ${size.$1}', (t) async {
      await fonts.setup(t);
      final inter = FontLoader('Inter')..addFont(Future.value(ByteData.sublistView(File('assets/fonts/Inter-Variable.ttf').readAsBytesSync())));
      await inter.load();
      t.view.physicalSize = size.$2;
      t.view.padding = FakeViewPadding(top:size.$3,bottom:size.$4,left:size.$1.contains('notched')?44:0,right:size.$1.contains('notched')?44:0);
      final key = GlobalKey();
      final service = BothModalities(); final api = RecoveryApi(); final enrollment = testEnrollment(service, api);
      await t.pumpWidget(RepaintBoundary(key:key,child:MaterialApp(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(textScaler:TextScaler.linear(size.$5)),child:child!),home:phase=='before'?const old.EnableBiometricsScreen():EnableBiometricsScreen(biometricService:service,enrollment:enrollment))));
      await t.pumpAndSettle();
      for (final method in ['face','fingerprint']) {
        if (method=='fingerprint') {
          await t.ensureVisible(find.text('Fingerprint Scan'));
          await t.tap(find.text('Fingerprint Scan'));
          await t.pumpAndSettle();
        }
        final scroll=t.state<ScrollableState>(find.byType(Scrollable).first);
        scroll.position.jumpTo(0);await t.pumpAndSettle();
        await snap(t,key,'$phase/$method-top-${size.$1}');
        await t.ensureVisible(find.text('Not Right Now'));await t.pumpAndSettle();
        await snap(t,key,'$phase/$method-actions-${size.$1}');
      }
      await t.pumpWidget(const SizedBox());
    });
  }
}
