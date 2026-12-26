// Isolated, offline UI preview. No API clients or account actions are created.
import 'dart:async';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/features/auth/data/auth_bloc.dart';
import 'package:bonde/features/auth/presentation/login_screen.dart';
import 'package:bonde/features/auth/presentation/sign_up_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
class MockAuth extends Mock implements AuthBloc {}
void main(){
 WidgetsFlutterBinding.ensureInitialized();
 getIt.registerSingleton<UiFeedbackService>(UiFeedbackService());
 final bloc=MockAuth();
 when(()=>bloc.state).thenReturn(const AuthInitial());
 when(()=>bloc.stream).thenAnswer((_)=>const Stream<AuthState>.empty());
 final router=GoRouter(initialLocation:AppRoutes.login,routes:[
 GoRoute(path:AppRoutes.login,builder:(_,__)=>LoginScreen(bloc:bloc)),
 GoRoute(path:AppRoutes.register,builder:(_,__)=>SignUpScreen(bloc:bloc)),
 GoRoute(path:AppRoutes.forgotPassword,builder:(_,__)=>const Scaffold(body:Center(child:Text('Forgot Password — preview destination')))),
 ]);
 runApp(MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),scaffoldMessengerKey:AppGlobals.scaffoldMessengerKey,routerConfig:router));
}
