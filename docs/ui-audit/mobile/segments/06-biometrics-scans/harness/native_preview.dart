// Isolated visual/navigation preview: availability stays pending. No actual OS
// authentication, API client construction or enrollment operation occurs.
import 'dart:async';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/biometrics/presentation/enable_biometrics_screen.dart';
import 'package:bonde/features/biometrics/presentation/face_recognition_screen.dart';
import 'package:bonde/features/biometrics/presentation/fingerprint_scan_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'face_recognition_screen_before.dart' as oldFace;
import 'fingerprint_scan_screen_before.dart' as oldFinger;
class NoApi extends Mock implements ApiClient {}
class PendingBiometrics implements BiometricService {
 @override Future<bool> isBiometricAvailable()=>Completer<bool>().future;
 @override Future<bool> authenticate({required String reason})=>throw StateError('No real prompt in preview');
 @override Future<bool> isBiometricEnabled()async=>false;
 @override Future<void> setBiometricEnabled(bool enabled)=>throw StateError('No enrollment in preview');
}
void main(){
 WidgetsFlutterBinding.ensureInitialized();final initial=WidgetsBinding.instance.platformDispatcher.defaultRouteName;final service=PendingBiometrics();final api=NoApi();
 final router=GoRouter(initialLocation:initial=='/'?AppRoutes.biometrics:initial,overridePlatformDefaultLocation:true,routes:[
  GoRoute(path:'/before-face',builder:(_,__)=>oldFace.FaceRecognitionScreen(biometricService:service,apiClient:api)),
  GoRoute(path:'/before-fingerprint',builder:(_,__)=>oldFinger.FingerprintScanScreen(biometricService:service,apiClient:api)),
  GoRoute(path:AppRoutes.biometrics,builder:(_,__)=>const EnableBiometricsScreen()),
  GoRoute(path:AppRoutes.faceRecognition,builder:(_,__)=>FaceRecognitionScreen(biometricService:service,apiClient:api)),
  GoRoute(path:AppRoutes.fingerprintScan,builder:(_,__)=>FingerprintScanScreen(biometricService:service,apiClient:api)),
  GoRoute(path:AppRoutes.home,builder:(_,__)=>const Scaffold(body:Text('HOME DESTINATION'))),
 ]);runApp(MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),routerConfig:router));
}
