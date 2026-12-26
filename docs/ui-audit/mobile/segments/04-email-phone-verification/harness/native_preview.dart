// Isolated verification preview. Every response is in memory. There are no
// API clients, accounts, email/SMS deliveries or real verification operations.
import 'dart:async';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/data/auth_bloc.dart';
import 'package:bonde/features/auth/presentation/phone_otp_screen.dart';
import 'package:bonde/features/auth/presentation/phone_verification_screen.dart';
import 'package:bonde/features/auth/presentation/verify_email_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'verify_email_screen_before.dart' as oldEmail;
import 'phone_verification_screen_before.dart' as oldPhone;
import 'phone_otp_screen_before.dart' as oldSms;
class PreviewVerificationAuth extends Mock implements AuthBloc{
 final _states=StreamController<AuthState>.broadcast();AuthState _state=const AuthInitial();
 bool failFirstPreparation=false;int preparationRequests=0;
 @override AuthState get state=>_state;
 @override Stream<AuthState> get stream=>_states.stream;
 @override bool get hasActiveSession=>false;
 void emitPreview(AuthState state){_state=state;_states.add(state);}
 @override void add(AuthEvent event){
  emitPreview(const AuthLoading());
  Future<void>.delayed(const Duration(milliseconds:400),(){switch(event){
   case AuthResendVerificationOtp():preparationRequests++;emitPreview(failFirstPreparation&&preparationRequests==1?const AuthFailure('Could not prepare email verification. Please request a new code.'):AuthNeedsVerification(email:event.email,registrationToken:'synthetic-registration-ticket'));
   case AuthVerifyEmailRequested():emitPreview(AuthEmailVerified(email:event.email));
   case AuthUpdatePhoneRequested():emitPreview(AuthNeedsPhoneVerification(phone:event.phone));
   case AuthResendPhoneOtp():emitPreview(AuthPhoneCodeSent(phone:event.phone));
   case AuthVerifyPhoneOtpRequested():emitPreview(const AuthSuccess());
   case AuthLogoutRequested():emitPreview(const AuthLoggedOut());
   default:emitPreview(const AuthFailure('Unsupported offline preview action'));
  }});
 }
}
void main(){
 WidgetsFlutterBinding.ensureInitialized();getIt.registerSingleton<UiFeedbackService>(UiFeedbackService());
 final initial=WidgetsBinding.instance.platformDispatcher.defaultRouteName;final b=PreviewVerificationAuth()..failFirstPreparation=initial.startsWith('/email-unavailable');
 final router=GoRouter(initialLocation:initial=='/'?'/preview':initial,overridePlatformDefaultLocation:true,routes:[
  GoRoute(path:'/preview',builder:(c,_)=>Scaffold(body:SafeArea(child:ListView(children:[for(final route in ['/before-email','/before-phone','/before-sms','/verify-email?email=audit@example.com&token=synthetic-ticket','/phone-verification','/phone-otp?phone=%2B2348123456789','/email-unavailable'])TextButton(onPressed:()=>c.go(route),child:Text(route))])))),
  GoRoute(path:'/before-email',builder:(_,_)=>oldEmail.VerifyEmailScreen(bloc:b,email:'audit@example.com',registrationToken:'synthetic-ticket')),
  GoRoute(path:'/before-phone',builder:(_,_)=>oldPhone.PhoneVerificationScreen(bloc:b)),
  GoRoute(path:'/before-sms',builder:(_,_)=>oldSms.PhoneOtpScreen(bloc:b,phone:'+2348123456789')),
  GoRoute(path:AppRoutes.verifyEmail,builder:(_,s)=>VerifyEmailScreen(bloc:b,email:s.uri.queryParameters['email']??'audit@example.com',registrationToken:s.uri.queryParameters['token'])),
  GoRoute(path:'/email-unavailable',builder:(_,_)=>VerifyEmailScreen(bloc:b,email:'audit@example.com')),
  GoRoute(path:AppRoutes.phoneVerification,builder:(_,s)=>PhoneVerificationScreen(bloc:b,initialPhone:s.uri.queryParameters['phone'])),
  GoRoute(path:AppRoutes.phoneOtp,builder:(_,s)=>PhoneOtpScreen(bloc:b,phone:s.uri.queryParameters['phone']??'')),
  GoRoute(path:AppRoutes.login,builder:(_,_)=>const Scaffold(body:Center(child:Text('LOGIN DESTINATION')))),
  GoRoute(path:AppRoutes.home,builder:(_,_)=>const Scaffold(body:Center(child:Text('HOME DESTINATION')))),
 ]);
 runApp(MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),scaffoldMessengerKey:AppGlobals.scaffoldMessengerKey,routerConfig:router));
}
