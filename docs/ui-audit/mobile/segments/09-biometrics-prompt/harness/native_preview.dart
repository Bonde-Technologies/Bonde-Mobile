// Disposable Android preview. No account/network, and unlock preferences stay
// in memory. Synthetic modes never invoke OS authentication. Native-capability
// mode is used only to verify the unenrolled emulator's read-only capability gate.
import 'dart:async';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/biometrics/presentation/widgets/biometric_scan_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../../../test/helpers/biometric_prompt_fakes.dart';
import 'biometric_scan_screen_before.dart' as old;
import 'biometric_service_before.dart' as legacy;
int? launchAt;
void event(String name){debugPrint('PROMPT_AUDIT $name elapsedMs=${launchAt==null?-1:DateTime.now().millisecondsSinceEpoch-launchAt!}');}
class NativePreviewService implements BiometricService,DetailedBiometricService,BiometricPromptService {
 NativePreviewService(this.before);
 final bool before;
 final current=LocalAuthBiometricService(const FlutterSecureStorage());
 final previous=legacy.LocalAuthBiometricService(const FlutterSecureStorage());
 @override Future<BiometricCapability> checkCapability()=>current.checkCapability();
 @override Future<bool> isBiometricAvailable()async=>(await checkCapability()).ready;
 @override Future<bool> isBiometricEnabled()async=>false;
 @override Future<void> setBiometricEnabled(bool enabled)async{event('in_memory_preference');}
 @override Future<bool> authenticate({required String reason})async=>(await verify(reason:reason)).succeeded;
 @override Future<BiometricOutcome> verify({required String reason}){event('native_authenticate');return before?previous.verify(reason:reason):current.verify(reason:reason);}
 @override BiometricPrompt beginPrompt({required String reason}){
  event('native_authenticate');final owned=current.beginPrompt(reason:reason);
  return BiometricPrompt(operation:()=>owned.result,onCancel:()async{event('native_stop');await owned.cancel();});
 }
}
class TimedSyntheticService extends PromptTestService {
 @override Future<BiometricOutcome> verify({required String reason}) {event('synthetic_authenticate');return super.verify(reason:reason);}
 @override BiometricPrompt beginPrompt({required String reason})=>BiometricPrompt(operation:()=>verify(reason:reason),onCancel:()async{stops++;event('synthetic_stop');});
}
void main(){
 WidgetsFlutterBinding.ensureInitialized();SharedPreferences.setMockInitialValues({});
 final router=GoRouter(initialLocation:'/menu',overridePlatformDefaultLocation:true,routes:[
  GoRoute(path:'/menu',builder:(context,_)=>Scaffold(body:SafeArea(child:ListView(children:[
   const Text('ISOLATED NATIVE PROMPT PREVIEW'),
   for(final phase in ['before','after']) ...[
    FilledButton(onPressed:(){launchAt=DateTime.now().millisecondsSinceEpoch;event('continue');context.push('/$phase-synthetic');},child:Text('${phase=='before'?'Before':'After'} synthetic device')),
    FilledButton(onPressed:(){launchAt=DateTime.now().millisecondsSinceEpoch;event('continue');context.push('/$phase-native');},child:Text('${phase=='before'?'Before':'After'} native capability')),
   ],
  ])))),
  for(final phase in ['before','after'])GoRoute(path:'/$phase-synthetic',builder:(_,_) {final service=TimedSyntheticService();final api=promptApi();return phase=='before'?old.BiometricScanScreen(method:old.BiometricScanMethod.device,biometricService:service,apiClient:api):BiometricScanScreen(method:BiometricScanMethod.device,biometricService:service,apiClient:api);}),
  for(final phase in ['before','after'])GoRoute(path:'/$phase-native',builder:(_,_) {final service=NativePreviewService(phase=='before');final api=promptApi();return phase=='before'?old.BiometricScanScreen(method:old.BiometricScanMethod.device,biometricService:service,apiClient:api):BiometricScanScreen(method:BiometricScanMethod.device,biometricService:service,apiClient:api);}),
  GoRoute(path:AppRoutes.biometrics,builder:(context,_)=>Scaffold(body:SafeArea(child:FilledButton(onPressed:()=>context.go('/menu'),child:const Text('Return to preview'))))),
  GoRoute(path:AppRoutes.home,builder:(_,_)=>const Scaffold(body:SafeArea(child:Text('IN-MEMORY HOME DESTINATION')))),
 ]);
 runApp(MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),routerConfig:router));
}
