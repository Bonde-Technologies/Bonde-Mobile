import '../../../../39-consolidated-final-mobile-fix/harness/sweep/capture_fonts.dart';
import '../../../../../../../../test/helpers/biometric_enrollment_fakes.dart' show testEnrollment;
import 'dart:io';
import 'dart:ui' as ui;
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/biometrics/presentation/widgets/biometric_scan_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../../entry_audit_test.dart' as fonts;
import '../../../../07-biometrics-results/harness/biometric_scan_screen_before.dart' as old;
class SyntheticBiometrics implements BiometricService {
 SyntheticBiometrics(this.success);final bool success;
 @override Future<bool> isBiometricAvailable()async=>true;
 @override Future<bool> authenticate({required String reason})async=>success;
 @override Future<bool> isBiometricEnabled()async=>false;
 @override Future<void> setBiometricEnabled(bool enabled)async{}
}
class SyntheticApi extends Mock implements ApiClient {
 @override Future<Response<T>> post<T>(String path,{Object? data,Map<String,dynamic>? queryParameters,CancelToken? cancelToken,bool showProcessing=true})async=>Response<T>(requestOptions:RequestOptions(path:path),data:<String,dynamic>{'status':'ok'}as T,statusCode:200);
}
final output='${Directory.current.path}/docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/07-biometrics-results';
Future<void> snap(WidgetTester t,GlobalKey key,String name)async{
 await t.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:120));});await t.pumpAndSettle();
 final b=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
 await t.runAsync(()async{final i=await b.toImage(pixelRatio:1);final data=await i.toByteData(format:ui.ImageByteFormat.png);File('$output/$name.png').writeAsBytesSync(data!.buffer.asUint8List());i.dispose();});expect(t.takeException(),isNull);
}
void main(){ setUpAll(loadFallbackFont);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/07-biometrics-results/after').createSync(recursive:true);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/07-biometrics-results/before').createSync(recursive:true);
 const phase=String.fromEnvironment('PHASE',defaultValue:'before');
 final sizes=[('390x844',const Size(390,844),47.0,34.0,1.0),('320x568',const Size(320,568),20.0,0.0,1.0),('360x640-text150',const Size(360,640),24.0,24.0,1.5),('414x896',const Size(414,896),44.0,34.0,1.0),('430x932-text200',const Size(430,932),59.0,34.0,2.0),('568x320-landscape',const Size(568,320),0.0,24.0,1.0),('600x960-foldable',const Size(600,960),24.0,24.0,1.5),('320x568-text200',const Size(320,568),20.0,0.0,2.0),('844x390-notched',const Size(844,390),0.0,21.0,1.0),('844x390-notched-text200',const Size(844,390),0.0,21.0,2.0)];
 for(final size in sizes){for(final method in ['face','fingerprint']){for(final success in [true,false]){testWidgets('$phase $method ${success?'success':'failure'} ${size.$1}',(t)async{
  SharedPreferences.setMockInitialValues({});await fonts.setup(t);t.view.physicalSize=size.$2;t.view.padding=FakeViewPadding(top:size.$3,bottom:size.$4,left:size.$1.contains('notched')?44:0,right:size.$1.contains('notched')?44:0);
  final service=SyntheticBiometrics(success);final api=SyntheticApi();final key=GlobalKey();final router=GoRouter(initialLocation:'/scan',routes:[GoRoute(path:'/scan',builder:(_,__)=>phase=='before'?old.BiometricScanScreen(method:method=='face'?old.BiometricScanMethod.face:old.BiometricScanMethod.fingerprint,biometricService:service,apiClient:api):BiometricScanScreen(enrollment:testEnrollment(service,api),method:method=='face'?BiometricScanMethod.face:BiometricScanMethod.fingerprint,biometricService:service,apiClient:api)),GoRoute(path:'/home',builder:(_,__)=>const Scaffold(body:Text('HOME')))]);addTearDown(router.dispose);
  await t.pumpWidget(RepaintBoundary(key:key,child:MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),routerConfig:router,builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(textScaler:TextScaler.linear(size.$5)),child:child!))));await t.pump();await t.pumpAndSettle();
  await snap(t,key,'$phase/$method-${success?'success':'failure'}-top-${size.$1}');
  await t.ensureVisible(find.widgetWithText(FilledButton,success?'Continue':'Retry'));await snap(t,key,'$phase/$method-${success?'success':'failure'}-action-${size.$1}');
  await t.pumpWidget(const SizedBox());
 });}}}
}
