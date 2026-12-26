// Isolated synthetic result preview. Preferences are in memory; the service
// never invokes an OS prompt and the API mock never constructs a network client.
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/biometrics/presentation/widgets/biometric_scan_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'biometric_scan_screen_before.dart' as old;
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
void main(){
 WidgetsFlutterBinding.ensureInitialized();SharedPreferences.setMockInitialValues({});final initial=WidgetsBinding.instance.platformDispatcher.defaultRouteName;
 final router=GoRouter(initialLocation:initial=='/'?'/after-face-failure':initial,overridePlatformDefaultLocation:true,routes:[
  for(final phase in ['before','after'])for(final method in ['face','fingerprint'])for(final success in [true,false])GoRoute(path:'/$phase-$method-${success?'success':'failure'}',builder:(_,__){final service=SyntheticBiometrics(success);final api=SyntheticApi();return phase=='before'?old.BiometricScanScreen(method:method=='face'?old.BiometricScanMethod.face:old.BiometricScanMethod.fingerprint,biometricService:service,apiClient:api):BiometricScanScreen(method:method=='face'?BiometricScanMethod.face:BiometricScanMethod.fingerprint,biometricService:service,apiClient:api);}),
  GoRoute(path:AppRoutes.biometrics,builder:(_,__)=>const Scaffold(body:Text('SETUP DESTINATION'))),
  GoRoute(path:AppRoutes.home,builder:(_,__)=>const Scaffold(body:Text('HOME DESTINATION'))),
 ]);runApp(MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),routerConfig:router));
}
