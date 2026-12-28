import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/onboarding/presentation/onboarding_screen.dart';
import 'package:bonde/features/onboarding/presentation/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
// Isolated native entry preview: no DI, network, token storage or account calls.
void main(){
 WidgetsFlutterBinding.ensureInitialized();
 final route=WidgetsBinding.instance.platformDispatcher.defaultRouteName;
 final router=GoRouter(initialLocation:route=='/'?'/':route,routes:[
 GoRoute(path:'/',builder:(context,state)=>SplashScreen(onFinished:(){debugPrint('ENTRY_SPLASH_COMPLETED');context.go('/onboarding');})),
 GoRoute(path:'/splash-preview',builder:(context,state)=>SplashScreen(onFinished:()=>debugPrint('ENTRY_SPLASH_COMPLETED'))),
 GoRoute(path:'/onboarding',builder:(_,__)=>const OnboardingScreen()),
 GoRoute(path:AppRoutes.login,builder:(_,__)=>const Scaffold(body:Center(child:Text('LOGIN DESTINATION')))),
 GoRoute(path:AppRoutes.register,builder:(_,__)=>const Scaffold(body:Center(child:Text('REGISTER DESTINATION')))),
 ]);
 runApp(MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),routerConfig:router));
}
