// Isolated UI preview. Scan destinations are inert labels: no biometric service,
// authentication prompt, API client, account or enrollment operation is created.
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/biometrics/presentation/enable_biometrics_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'enable_biometrics_screen_before.dart' as old;
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final initial = WidgetsBinding.instance.platformDispatcher.defaultRouteName;
  final router = GoRouter(initialLocation:initial=='/'?AppRoutes.biometrics:initial,overridePlatformDefaultLocation:true,routes:[
    GoRoute(path:'/before-setup',builder:(_,__)=>const old.EnableBiometricsScreen()),
    GoRoute(path:AppRoutes.biometrics,builder:(_,__)=>const EnableBiometricsScreen()),
    GoRoute(path:AppRoutes.faceRecognition,builder:(_,__)=>const Scaffold(body:Center(child:Text('FACE SCAN DESTINATION')))),
    GoRoute(path:AppRoutes.fingerprintScan,builder:(_,__)=>const Scaffold(body:Center(child:Text('FINGERPRINT SCAN DESTINATION')))),
    GoRoute(path:AppRoutes.home,builder:(_,__)=>const Scaffold(body:Center(child:Text('HOME DESTINATION')))),
  ]);
  runApp(MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),routerConfig:router));
}
