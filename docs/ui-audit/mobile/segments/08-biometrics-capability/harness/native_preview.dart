// Isolated UI preview. Synthetic services and in-memory prefs; no server writes.
// /platform-check only probes real OS capability, never invokes authentication.
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/biometrics/presentation/enable_biometrics_screen.dart';
import 'package:bonde/features/biometrics/presentation/widgets/biometric_scan_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'enable_biometrics_screen_before.dart' as oldSetup;
import 'biometric_scan_screen_before.dart' as oldScan;
import 'fixtures.dart';
void main(){
 WidgetsFlutterBinding.ensureInitialized();SharedPreferences.setMockInitialValues({});
 getIt.registerSingleton<BiometricService>(SyntheticBiometrics('generic'));
 final initial=WidgetsBinding.instance.platformDispatcher.defaultRouteName;
 final router=GoRouter(initialLocation:initial=='/'?'/after-generic':initial,overridePlatformDefaultLocation:true,routes:[
  for(final phase in ['before','after'])for(final scenario in ['generic','face','fingerprint','no-hardware','not-enrolled','unavailable','canceled','temporary-lockout','locked-out'])GoRoute(path:'/$phase-$scenario',builder:(_,__){
    final service=SyntheticBiometrics(scenario);final api=SyntheticApi();
    final scan=['canceled','temporary-lockout','locked-out'].contains(scenario);
    return scan ? (phase=='before'?oldScan.BiometricScanScreen(method:oldScan.BiometricScanMethod.face,biometricService:service,apiClient:api):BiometricScanScreen(method:BiometricScanMethod.device,biometricService:service,apiClient:api))
      : (phase=='before'?const oldSetup.EnableBiometricsScreen():EnableBiometricsScreen(biometricService:service));
  }),
  GoRoute(path:AppRoutes.deviceBiometrics,builder:(_,__)=>BiometricScanScreen(method:BiometricScanMethod.device,biometricService:SyntheticBiometrics('canceled'),apiClient:SyntheticApi())),
  GoRoute(path:AppRoutes.biometrics,builder:(_,__)=>const Scaffold(body:SafeArea(child:Text('SETUP DESTINATION')))),
  GoRoute(path:AppRoutes.home,builder:(_,__)=>const Scaffold(body:SafeArea(child:Text('HOME DESTINATION')))),
  GoRoute(path:'/platform-check',builder:(_,__)=>Scaffold(body:SafeArea(child:FutureBuilder<BiometricCapability>(future:LocalAuthBiometricService(const FlutterSecureStorage()).checkCapability(),builder:(context,snapshot)=>Text(snapshot.hasData?'NATIVE CAPABILITY: ${snapshot.data!.issue?.name ?? snapshot.data!.modalities.map((m)=>m.name).join(',')}':'CHECKING NATIVE CAPABILITY'))))),
 ]);runApp(MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),routerConfig:router));
}
