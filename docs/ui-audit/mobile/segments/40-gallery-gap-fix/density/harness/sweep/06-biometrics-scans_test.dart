import '../../../../39-consolidated-final-mobile-fix/harness/sweep/capture_fonts.dart';
import '../../../../../../../../test/helpers/biometric_enrollment_fakes.dart' show testEnrollment;
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/biometrics/presentation/face_recognition_screen.dart';
import 'package:bonde/features/biometrics/presentation/fingerprint_scan_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import '../../../../../entry_audit_test.dart' as fonts;
import '../../../../06-biometrics-scans/harness/face_recognition_screen_before.dart' as oldFace;
import '../../../../06-biometrics-scans/harness/fingerprint_scan_screen_before.dart' as oldFinger;
class NoApi extends Mock implements ApiClient {}
class PendingBiometrics implements BiometricService {
  final availability=Completer<bool>();
  @override Future<bool> isBiometricAvailable()=>availability.future;
  @override Future<bool> authenticate({required String reason})=>throw StateError('No real prompt in captures');
  @override Future<bool> isBiometricEnabled()async=>false;
  @override Future<void> setBiometricEnabled(bool enabled)=>throw StateError('No enrollment in captures');
}
final output='${Directory.current.path}/docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/06-biometrics-scans';
Future<void> snap(WidgetTester t,GlobalKey key,String name)async{
 await t.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:150));});await t.pump();
 final b=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
 await t.runAsync(()async{final i=await b.toImage(pixelRatio:1);final data=await i.toByteData(format:ui.ImageByteFormat.png);File('$output/$name.png').writeAsBytesSync(data!.buffer.asUint8List());i.dispose();});expect(t.takeException(),isNull);
}
void main(){ setUpAll(loadFallbackFont);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/06-biometrics-scans/after').createSync(recursive:true);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/06-biometrics-scans/before').createSync(recursive:true);
 const phase=String.fromEnvironment('PHASE',defaultValue:'before');
 final sizes=[('390x844',const Size(390,844),47.0,34.0,1.0),('320x568',const Size(320,568),20.0,0.0,1.0),('360x640-text150',const Size(360,640),24.0,24.0,1.5),('414x896',const Size(414,896),44.0,34.0,1.0),('430x932-text200',const Size(430,932),59.0,34.0,2.0),('568x320-landscape',const Size(568,320),0.0,24.0,1.0),('600x960-foldable',const Size(600,960),24.0,24.0,1.5),('320x568-text200',const Size(320,568),20.0,0.0,2.0),('844x390-notched',const Size(844,390),0.0,21.0,1.0),('844x390-notched-text200',const Size(844,390),0.0,21.0,2.0)];
 for(final size in sizes){for(final method in ['face','fingerprint']){testWidgets('$phase $method ${size.$1}',(t)async{
  await fonts.setup(t);t.view.physicalSize=size.$2;t.view.padding=FakeViewPadding(top:size.$3,bottom:size.$4,left:size.$1.contains('notched')?44:0,right:size.$1.contains('notched')?44:0);
  final service=PendingBiometrics();final api=NoApi();final key=GlobalKey();final router=GoRouter(initialLocation:'/scan',routes:[GoRoute(path:'/scan',builder:(_,__){if(method=='face')return phase=='before'?oldFace.FaceRecognitionScreen(biometricService:service,apiClient:api):FaceRecognitionScreen(biometricService:service,apiClient:api,enrollment:testEnrollment(service,api));return phase=='before'?oldFinger.FingerprintScanScreen(biometricService:service,apiClient:api):FingerprintScanScreen(biometricService:service,apiClient:api,enrollment:testEnrollment(service,api));})]);addTearDown(router.dispose);
  await t.pumpWidget(RepaintBoundary(key:key,child:MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),routerConfig:router,builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(textScaler:TextScaler.linear(size.$5)),child:child!))));
  await t.pump();await t.pump(const Duration(milliseconds:1400));await snap(t,key,'$phase/$method-preparing-${size.$1}');
  await t.pump(const Duration(seconds:3));await snap(t,key,'$phase/$method-waiting-${size.$1}');
  final instruction=phase=='before'?(method=='face'?'Scanning facial coordinates. Keep head inside the guide brackets.':'Press firmly and hold. Keep your finger on the home sensor.'):'Checking device\navailability…';
  await t.ensureVisible(find.text(instruction));await snap(t,key,'$phase/$method-instruction-${size.$1}');
  await t.pumpWidget(const SizedBox());
 });}}
 for(final method in ['face','fingerprint']){testWidgets('$phase $method failure dismissed',(t)async{
  await fonts.setup(t);final service=PendingBiometrics()..availability.complete(false);final api=NoApi();final key=GlobalKey();
  final router=GoRouter(initialLocation:'/scan',routes:[GoRoute(path:'/scan',builder:(_,__){if(method=='face')return phase=='before'?oldFace.FaceRecognitionScreen(biometricService:service,apiClient:api):FaceRecognitionScreen(biometricService:service,apiClient:api,enrollment:testEnrollment(service,api));return phase=='before'?oldFinger.FingerprintScanScreen(biometricService:service,apiClient:api):FingerprintScanScreen(biometricService:service,apiClient:api,enrollment:testEnrollment(service,api));})]);addTearDown(router.dispose);
  await t.pumpWidget(RepaintBoundary(key:key,child:MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),routerConfig:router)));
  await t.pump();await t.pumpAndSettle();
  await t.tap(find.byKey(const ValueKey('biometric-sheet-close')));await t.pumpAndSettle();
  if(phase=='after'){await t.ensureVisible(find.widgetWithText(TextButton,'Retry'));}
  await snap(t,key,'$phase/$method-failure-dismissed-390x844');await t.pumpWidget(const SizedBox());
 });}

}
