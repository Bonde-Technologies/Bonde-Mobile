// Isolated recovery UI preview. All requests are simulated in memory; there
// are no API clients, real accounts, email requests or credential changes.
import 'dart:async';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/data/auth_bloc.dart';
import 'package:bonde/features/auth/presentation/forgot_password_screen.dart';
import 'package:bonde/features/auth/presentation/forgot_password_otp_screen.dart';
import 'package:bonde/features/auth/presentation/set_new_password_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'forgot_password_screen_before.dart' as oldRequest;
import 'forgot_password_otp_screen_before.dart' as oldCode;
import 'set_new_password_screen_before.dart' as oldPassword;
class PreviewAuth extends Mock implements AuthBloc {
 final _states=StreamController<AuthState>.broadcast();
 AuthState _state=const AuthInitial();
 @override AuthState get state=>_state;
 @override Stream<AuthState> get stream=>_states.stream;
 void emitPreview(AuthState value){_state=value;_states.add(value);}
 @override void add(AuthEvent event){
   emitPreview(const AuthLoading());
   Future<void>.delayed(const Duration(milliseconds:400),(){
    switch(event){
     case AuthForgotPasswordRequested():emitPreview(AuthNeedsVerification(email:event.email,isResetFlow:true));
     case AuthVerifyResetOtpRequested():emitPreview(AuthResetTokenReady(email:event.email,resetToken:'offline-preview-ticket'));
     case AuthResetPasswordRequested():emitPreview(const AuthSuccess());
     default:emitPreview(const AuthFailure('Unsupported offline preview action'));
    }
   });
 }
}
void main(){
 WidgetsFlutterBinding.ensureInitialized();getIt.registerSingleton<UiFeedbackService>(UiFeedbackService());
 final b=PreviewAuth();final initial=WidgetsBinding.instance.platformDispatcher.defaultRouteName;
 final router=GoRouter(initialLocation:initial=='/'?'/preview':initial,overridePlatformDefaultLocation:true,routes:[
  GoRoute(path:'/preview',builder:(c,_)=>Scaffold(body:SafeArea(child:ListView(children:[
    for(final route in ['/before-request','/before-code','/before-password',AppRoutes.forgotPassword,'${AppRoutes.verifyResetOtp}/audit@example.com','${AppRoutes.resetPassword}/offline-preview-ticket'])
      TextButton(onPressed:()=>c.go(route),child:Text(route)),
  ])))),
  GoRoute(path:'/before-request',builder:(_,__)=>oldRequest.ForgotPasswordScreen(bloc:b)),
  GoRoute(path:'/before-code',builder:(_,__)=>oldCode.ForgotPasswordOtpScreen(bloc:b,email:'audit@example.com')),
  GoRoute(path:'/before-password',builder:(_,__)=>oldPassword.SetNewPasswordScreen(bloc:b,resetToken:'offline-preview-ticket')),
  GoRoute(path:AppRoutes.login,builder:(c,_)=>Scaffold(body:Center(child:Column(mainAxisSize:MainAxisSize.min,children:[const Text('LOGIN DESTINATION'),TextButton(onPressed:()=>c.go('/preview'),child:const Text('Preview menu'))])))),
  GoRoute(path:AppRoutes.forgotPassword,builder:(_,s)=>ForgotPasswordScreen(bloc:b,initialEmail:s.uri.queryParameters['email'])),
  GoRoute(path:'${AppRoutes.verifyResetOtp}/:email',builder:(_,s)=>ForgotPasswordOtpScreen(bloc:b,email:s.pathParameters['email']!)),
  GoRoute(path:'${AppRoutes.resetPassword}/:resetToken',builder:(_,s)=>SetNewPasswordScreen(bloc:b,resetToken:s.pathParameters['resetToken']!)),
 ]);
 runApp(MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),scaffoldMessengerKey:AppGlobals.scaffoldMessengerKey,routerConfig:router));
}
