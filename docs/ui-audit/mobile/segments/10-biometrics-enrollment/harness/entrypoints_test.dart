import 'dart:async';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/models/session_state.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/biometric_enrollment_recovery.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/biometrics/presentation/biometric_recovery_banner.dart';
import 'package:bonde/features/profile/presentation/security_screens.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../../../test/features/biometrics/biometric_enrollment_scope_test.dart' show TestSession, ready;
import '../../../../../../test/core/services/biometric_enrollment_recovery_test.dart' show RecoveryService, RecoveryApi;
import '../../../../../../test/helpers/biometric_enrollment_fakes.dart';
import '../../../entry_audit_test.dart' as fonts;
import 'captures_test.dart' show snap;
class EntryApi extends RecoveryApi {
 @override Future<Response<T>> get<T>(String path,{Map<String,dynamic>? queryParameters,CancelToken? cancelToken})async=>Response<T>(requestOptions:RequestOptions(path:path),data:<String,dynamic>{'autoLockSeconds':60} as T);
}
void main(){
 final sizes=[('390x844',const Size(390,844),47.0,34.0,1.0),('320x568',const Size(320,568),20.0,0.0,1.0),('360x640-text150',const Size(360,640),24.0,24.0,1.5),('414x896',const Size(414,896),44.0,34.0,1.0),('430x932-text200',const Size(430,932),59.0,34.0,2.0),('568x320-landscape',const Size(568,320),0.0,24.0,1.0),('600x960-foldable',const Size(600,960),24.0,24.0,1.5),('320x568-text200',const Size(320,568),20.0,0.0,2.0),('844x390-notched',const Size(844,390),0.0,21.0,1.0),('844x390-notched-text200',const Size(844,390),0.0,21.0,2.0)];
 for(final size in sizes){for(final scene in ['security','home-banner']){testWidgets('$scene ${size.$1}',(t)async {
  SharedPreferences.setMockInitialValues({});await fonts.setup(t);await (FontLoader('Inter')..addFont(rootBundle.load('assets/fonts/Inter-Variable.ttf'))).load();t.view.physicalSize=size.$2;t.view.padding=FakeViewPadding(top:size.$3,bottom:size.$4,left:size.$1.contains('notched')?44:0,right:size.$1.contains('notched')?44:0);
  final service=RecoveryService();final api=EntryApi();
  const journal=BiometricEnrollmentPending(accountId:'account-a',deviceId:'stable-install',enabled:true,reported:true);
  FlutterSecureStorage.setMockInitialValues({SecureBiometricEnrollmentStore.key:journal.encode()});
  const storage=FlutterSecureStorage();getIt.registerSingleton<FlutterSecureStorage>(storage);getIt.registerSingleton<BiometricService>(service);getIt.registerSingleton<ApiClient>(api);addTearDown(getIt.reset);
  final session=TestSession();final stream=StreamController<SessionState>.broadcast();addTearDown(stream.close);
  when(()=>session.state).thenAnswer((_)=>ready());when(()=>session.stream).thenAnswer((_)=>stream.stream);when(()=>session.enrollmentRevision).thenReturn(1);when(()=>session.isClosed).thenReturn(false);
  final memory=MemoryEnrollmentStore()..value=const BiometricEnrollmentPending(accountId:'test-account',deviceId:'stable-install',enabled:true,reported:true).encode();
  final recovery=testEnrollment(service,api,store:memory);
  final router=GoRouter(initialLocation:AppRoutes.home,routes:[GoRoute(path:AppRoutes.home,builder:(_,_)=>scene=='security'?SecurityScreen(enrollment:recovery):const Scaffold(body:Center(child:Text('Home content placeholder\nIsolated recovery banner preview',textAlign:TextAlign.center)))),GoRoute(path:AppRoutes.biometrics,builder:(_,_)=>const Scaffold(body:Text('SETUP')))]);addTearDown(router.dispose);final key=GlobalKey();
  await t.pumpWidget(BlocProvider<SessionCubit>.value(value:session,child:RepaintBoundary(key:key,child:MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),routerConfig:router,builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(textScaler:TextScaler.linear(size.$5)),child:scene=='security'?child!:BiometricRecoveryBanner(session:session,router:router,child:child!))))));await t.pumpAndSettle();
  final action=find.text(scene=='security'?'Resume Setup':'Review Setup');expect(action,findsOneWidget);await snap(t,key,'after/$scene-top-${size.$1}');await t.ensureVisible(action);await t.pump();expect(action.hitTestable(),findsOneWidget);await snap(t,key,'after/$scene-action-${size.$1}');expect(api.payloads,isEmpty);expect(service.writes,0);
  await t.pumpWidget(const SizedBox());
 });}}
}
