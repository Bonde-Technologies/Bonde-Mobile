import '../../../../39-consolidated-final-mobile-fix/harness/sweep/capture_fonts.dart';
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/services/biometric_enrollment_recovery.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/biometrics/presentation/enable_biometrics_screen.dart';
import 'package:bonde/features/biometrics/presentation/widgets/biometric_scan_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../../../../../test/helpers/biometric_enrollment_fakes.dart';
import '../../../../../../../../test/core/services/biometric_enrollment_recovery_test.dart' show RecoveryService, RecoveryApi;
import '../../../../../entry_audit_test.dart' as fonts;
import '../../../../10-biometrics-enrollment/harness/biometric_scan_screen_before.dart' as before;
import '../../../../10-biometrics-enrollment/harness/enable_biometrics_screen_before.dart' as beforeSetup;

class PreviewService extends RecoveryService implements DetailedBiometricService {
 bool canceled=false;int prompts=0;
 @override Future<BiometricCapability> checkCapability()async=>const BiometricCapability(modalities:{BiometricModality.device});
 @override Future<BiometricOutcome> verify({required String reason})async {prompts++;return canceled?const BiometricOutcome.failure(BiometricIssue.canceled):const BiometricOutcome.success();}
}
final output='${Directory.current.path}/docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/10-biometrics-enrollment';
Future<void> snap(WidgetTester t,GlobalKey key,String name)async {
 await t.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:100));});await t.pump();
 final boundary=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
 await t.runAsync(()async{final image=await boundary.toImage(pixelRatio:1);final bytes=await image.toByteData(format:ui.ImageByteFormat.png);File('$output/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());image.dispose();});
 expect(t.takeException(),isNull);
}
void main(){ setUpAll(loadFallbackFont);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/10-biometrics-enrollment/after').createSync(recursive:true);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/10-biometrics-enrollment/before').createSync(recursive:true);
 const phase=String.fromEnvironment('PHASE',defaultValue:'before');
 final sizes=[('390x844',const Size(390,844),47.0,34.0,1.0),('320x568',const Size(320,568),20.0,0.0,1.0),('360x640-text150',const Size(360,640),24.0,24.0,1.5),('414x896',const Size(414,896),44.0,34.0,1.0),('430x932-text200',const Size(430,932),59.0,34.0,2.0),('568x320-landscape',const Size(568,320),0.0,24.0,1.0),('600x960-foldable',const Size(600,960),24.0,24.0,1.5),('320x568-text200',const Size(320,568),20.0,0.0,2.0),('844x390-notched',const Size(844,390),0.0,21.0,1.0),('844x390-notched-text200',const Size(844,390),0.0,21.0,2.0)];
 for(final size in sizes){for(final method in ['device','face']){for(final scene in ['saving','failed-new','failed-existing','canceled-existing','recover-saving','pending-setup','success']){testWidgets('$phase $method $scene ${size.$1}',(t)async{
 SharedPreferences.setMockInitialValues({});await fonts.setup(t);await (FontLoader('Inter')..addFont(rootBundle.load('assets/fonts/Inter-Variable.ttf'))).load();t.view.physicalSize=size.$2;t.view.padding=FakeViewPadding(top:size.$3,bottom:size.$4,left:size.$1.contains('notched')?44:0,right:size.$1.contains('notched')?44:0);
 final service=PreviewService()..enabled=scene.endsWith('existing')..canceled=scene=='canceled-existing'..failWrite=scene.startsWith('failed');final api=RecoveryApi()..fail=scene=='failed-existing';final store=MemoryEnrollmentStore();
 if(scene=='recover-saving'||scene=='pending-setup')store.value=const BiometricEnrollmentPending(accountId:'test-account',deviceId:'stable-install',enabled:true,reported:true).encode();
 final enrollment=testEnrollment(service,api,store:store);final gate=Completer<void>();
 if(scene=='saving')api.gate=()=>gate.future;
 if(scene=='recover-saving')service.beforeWrite=(_)=>gate.future;
 final key=GlobalKey();
 Widget scan()=>phase=='before'?before.BiometricScanScreen(method:before.BiometricScanMethod.values.byName(method),biometricService:service,apiClient:api):BiometricScanScreen(method:BiometricScanMethod.values.byName(method),biometricService:service,apiClient:api,enrollment:enrollment);
 final router=GoRouter(initialLocation:'/preview',routes:[GoRoute(path:'/preview',builder:(_,_)=>scene=='pending-setup'?(phase=='before'?beforeSetup.EnableBiometricsScreen(biometricService:service):EnableBiometricsScreen(biometricService:service,enrollment:enrollment)):scan()),GoRoute(path:AppRoutes.biometrics,builder:(_,_)=>const Scaffold(body:Text('SETUP'))),GoRoute(path:AppRoutes.home,builder:(_,_)=>const Scaffold(body:Text('HOME')))]);addTearDown(router.dispose);
 await t.pumpWidget(RepaintBoundary(key:key,child:MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),routerConfig:router,builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(textScaler:TextScaler.linear(size.$5)),child:child!))));await t.pumpAndSettle();
 if(scene=='pending-setup'){expect(service.prompts,0);expect(api.payloads,isEmpty);expect(service.writes,0);}
 else {expect(service.prompts,1);if(scene=='success')expect(find.text('Biometrics Enabled'),findsOneWidget);if(scene.startsWith('failed')){expect(find.text('Could Not Finish Setup'),findsOneWidget);expect(service.enabled,scene=='failed-existing');}}
 await snap(t,key,'$phase/$method-$scene-top-${size.$1}');
 final action=scene=='pending-setup'?find.widgetWithText(FilledButton,phase=='before'?'Continue':'Resume Setup'):scene=='saving'||scene=='recover-saving'?find.text(phase=='after'&&scene=='recover-saving'?'Recovering biometric setup…':'Finishing biometric setup…'):find.byKey(const ValueKey('biometric-result-primary'));
 await t.ensureVisible(action);await t.pump();await snap(t,key,'$phase/$method-$scene-action-${size.$1}');
 if(!gate.isCompleted)gate.complete();await t.pumpAndSettle();await t.pumpWidget(const SizedBox());await t.pump();
 });}}}
}
