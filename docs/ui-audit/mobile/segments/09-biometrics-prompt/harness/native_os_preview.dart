// User-approved native OS verification on a disposable read-only emulator.
// A dummy PIN and virtual fingerprint are emulator-only; no real biometrics,
// account or network. Device metadata and enabled preferences stay in memory.
import 'dart:async';
import 'package:bonde/core/network/api_client.dart';
import 'package:dio/dio.dart';
import 'package:mocktail/mocktail.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/biometrics/presentation/widgets/biometric_scan_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'biometric_scan_screen_before.dart' as old;
import 'biometric_service_before.dart' as legacy;
int? launchAt;
int sequence=0;
String scenario='none';
Timer? exitTimer;
void event(String name){debugPrint('NATIVE_OS_AUDIT ${DateTime.now().millisecondsSinceEpoch} seq=$sequence scenario=$scenario event=$name elapsedMs=${launchAt==null?-1:DateTime.now().millisecondsSinceEpoch-launchAt!}');}
class LifecycleTrace with WidgetsBindingObserver {
 @override void didChangeAppLifecycleState(AppLifecycleState state)=>event('lifecycle_${state.name}');
}
class InMemoryApi extends Mock implements ApiClient {
 @override Future<Response<T>> post<T>(String path,{Object? data,Map<String,dynamic>? queryParameters,CancelToken? cancelToken,bool showProcessing=true})async{
  event('mock_metadata_report');return Response<T>(requestOptions:RequestOptions(path:path),data:<String,dynamic>{'status':'ok'}as T,statusCode:200);
 }
}
void Function()? controlledExit;

class NativePreviewService implements BiometricService,DetailedBiometricService,BiometricPromptService {
 NativePreviewService(this.before);
 final bool before;
 final current=LocalAuthBiometricService(const FlutterSecureStorage());
 final previous=legacy.LocalAuthBiometricService(const FlutterSecureStorage());
 @override Future<BiometricCapability> checkCapability()async{final cap=await current.checkCapability();event('capability_${cap.ready?'ready':cap.issue?.name}');return cap;}
 @override Future<bool> isBiometricAvailable()async=>(await checkCapability()).ready;
 @override Future<bool> isBiometricEnabled()async=>false;
 @override Future<void> setBiometricEnabled(bool enabled)async{event('in_memory_preference');}
 @override Future<bool> authenticate({required String reason})async=>(await verify(reason:reason)).succeeded;
 @override Future<BiometricOutcome> verify({required String reason})async{event('native_authenticate');final outcome=await (before?previous.verify(reason:reason):current.verify(reason:reason));event('native_result_${outcome.issue?.name ?? 'success'}');return outcome;}
 @override BiometricPrompt beginPrompt({required String reason}){
  event('native_authenticate');final owned=current.beginPrompt(reason:reason);
  if(scenario.contains('exit')||scenario.contains('cover')){exitTimer?.cancel();exitTimer=Timer(const Duration(seconds:8),(){event('controlled_route_change');controlledExit?.call();});}
  return BiometricPrompt(operation:()async{final outcome=await owned.result;exitTimer?.cancel();event('native_result_${outcome.issue?.name ?? 'success'}');return outcome;},onCancel:()async{event('native_stop');await owned.cancel();event('native_stop_ack');});
 }
}
void main(){
 WidgetsFlutterBinding.ensureInitialized();SharedPreferences.setMockInitialValues({});WidgetsBinding.instance.addObserver(LifecycleTrace());
 late GoRouter router;
 void start(String name){exitTimer?.cancel();scenario=name;sequence++;launchAt=DateTime.now().millisecondsSinceEpoch;event('continue');controlledExit=()=>name.contains('cover')?unawaited(router.push('/cover')):router.go('/menu');router.push('/$name');}
 router=GoRouter(initialLocation:'/menu',overridePlatformDefaultLocation:true,routes:[
  GoRoute(path:'/menu',builder:(context,_)=>Scaffold(body:SafeArea(child:ListView(children:[
   const Text('APPROVED EMULATOR NATIVE OS TEST'),
   for(final name in ['before','after','after-exit','after-cover'])FilledButton(onPressed:()=>start(name),child:Text('Start $name native')),
  ])))),
  for(final name in ['before','after','after-exit','after-cover'])GoRoute(path:'/$name',builder:(_,_) {final service=NativePreviewService(name=='before');final api=InMemoryApi();return name=='before'?old.BiometricScanScreen(method:old.BiometricScanMethod.device,biometricService:service,apiClient:api):BiometricScanScreen(method:BiometricScanMethod.device,biometricService:service,apiClient:api);}),
  GoRoute(path:'/cover',builder:(context,_)=>Scaffold(body:SafeArea(child:Column(children:[const Text('CONTROLLED COVER ROUTE'),FilledButton(onPressed:()=>context.pop(),child:const Text('Return to scan'))])))),
  GoRoute(path:AppRoutes.biometrics,builder:(context,_)=>Scaffold(body:SafeArea(child:FilledButton(onPressed:()=>context.go('/menu'),child:const Text('Return to preview'))))),
  GoRoute(path:AppRoutes.home,builder:(_,_)=>const Scaffold(body:SafeArea(child:Text('IN-MEMORY HOME DESTINATION')))),
 ]);
 runApp(MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),routerConfig:router));
}
