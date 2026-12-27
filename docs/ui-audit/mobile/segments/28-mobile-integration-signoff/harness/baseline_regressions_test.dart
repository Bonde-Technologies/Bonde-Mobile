import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dio/dio.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/models/session_state.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/storage/offline_cache.dart';
import 'package:bonde/core/notifications/push_service.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/services/profile_preferences.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_bottom_nav_bar.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import '../../../../../../test/helpers/passcode_entry_fakes.dart';
import '../../../../../../test/helpers/asset_mock.dart';
import '../../../../../../test/core/network/session_epoch_test.dart' as network;
import 'before/lib/core/router/app_router.dart';
import 'before/lib/core/network/auth_interceptor.dart';
import 'before/lib/core/network/token_refresh_interceptor.dart';
import 'integration_fixture.dart';
void main(){
 late FixtureApi api;late EntrySession entry;late GoRouter router;
 setUp(()async{SharedPreferences.setMockInitialValues({});await ProfilePreferences.instance.bind(null);await ProfilePreferences.instance.bind('fixture-owner');dotenv.loadFromString(envString:'AUDIT_FIXTURE=true');configureDependencies(flavorOverride:'dev');getIt.allowReassignment=true;getIt.registerSingleton<OfflineCache>(FixtureCache());getIt.registerSingleton<AppConfig>(fixtureConfig);api=FixtureApi();getIt.registerSingleton<ApiClient>(api);getIt.registerSingleton<BiometricService>(FixtureBio());getIt.registerSingleton<PushService>(FixturePush());entry=EntrySession(unlocked:true,id:'fixture-owner');router=createRouter(entry.cubit);});
 tearDown(()async{router.dispose();await entry.close();await getIt.reset();await ProfilePreferences.instance.bind(null);});
 Future<void> mount(WidgetTester t,String path)async{mockImageAssets(t);t.view.physicalSize=const Size(390,844);t.view.devicePixelRatio=1;addTearDown(t.view.resetPhysicalSize);addTearDown(t.view.resetDevicePixelRatio);router.go(path);await t.pumpWidget(BlocProvider<SessionCubit>.value(value:entry.cubit,child:MaterialApp.router(theme:BondeTheme.dark(),routerConfig:router)));await t.pumpAndSettle();}
 testWidgets('archived locked destination is lost after unlock',(t)async{entry.state=EntrySession.ready(id:'fixture-owner');await mount(t,'/app/transactions/example-transaction');entry.cubit.unlockPasscode();router.go('/app/home');await t.pumpAndSettle();expect(router.state.uri.path,'/app/home');});
 testWidgets('archived retained Wallet never reads replacement account',(t)async{await mount(t,'/app/wallet');api.account='replacement';entry.revision++;entry.state=EntrySession.ready(id:'replacement',unlocked:true);entry.events.add(entry.state);await t.pumpAndSettle();expect(api.walletReads.last,'fixture-owner');});
 testWidgets('archived fallback displays raw query data',(t)async{await mount(t,'/app/unavailable?private=synthetic-example');expect(find.textContaining('synthetic-example'),findsOneWidget);});
 testWidgets('archived central action continues after account replacement',(t)async{await mount(t,'/app/home');unawaited(showFeatureHub(t.element(find.byType(BondeBottomNavBar))));await t.pumpAndSettle();api.account='replacement';entry.revision++;entry.state=EntrySession.ready(id:'replacement',unlocked:true);entry.events.add(entry.state);await t.pumpAndSettle();await t.tap(find.text('Profile').last);await t.pumpAndSettle();expect(router.state.uri.path,'/app/profile');});
 test('archived stale 401 replays a POST with replacement bearer',()async{final tokens=network.Tokens();final started=Completer<void>(),gate=Completer<void>();final apiAdapter=network.Adapter((_)async{started.complete();await gate.future;return network.json({},status:401);});final retryAdapter=network.Adapter((_)=>network.json({}));final bare=Dio()..httpClientAdapter=retryAdapter;final dio=Dio()..httpClientAdapter=apiAdapter..interceptors.add(AuthInterceptor(tokens))..interceptors.add(TokenRefreshInterceptor(refreshDio:bare,tokenStorage:tokens));addTearDown(()=>dio.close(force:true));addTearDown(()=>bare.close(force:true));final call=dio.post<dynamic>('https://example.test/owned',data:{'synthetic':'intent'});await started.future;tokens.access='replacement-access';gate.complete();await call;expect(retryAdapter.requests.single.headers['Authorization'],'Bearer replacement-access');expect(retryAdapter.requests.single.method,'POST');});
}
