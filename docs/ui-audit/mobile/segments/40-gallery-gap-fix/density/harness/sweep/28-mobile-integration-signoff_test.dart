import '../../../../39-consolidated-final-mobile-fix/harness/sweep/capture_fonts.dart';
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/models/session_state.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/storage/offline_cache.dart';
import 'package:bonde/core/notifications/push_service.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/services/profile_preferences.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_app_text_scaling.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/profile/presentation/settings_screens.dart';
import '../../../../../../../../test/helpers/passcode_entry_fakes.dart';
import '../../../../21-ai-complete/harness/capture_before_test.dart' as matrix;
import '../../../../28-mobile-integration-signoff/harness/integration_fixture.dart';
import 'package:bonde/core/router/app_router.dart';
const out='docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/28-mobile-integration-signoff/after';

void main(){ setUpAll(loadFallbackFont);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/28-mobile-integration-signoff/after').createSync(recursive:true);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/28-mobile-integration-signoff/before').createSync(recursive:true);WidgetController.hitTestWarningShouldBeFatal=true;
for(final cfg in matrix.configs){group(cfg.name,(){late FixtureApi api;late EntrySession entry;late GoRouter router;
setUp(()async{SharedPreferences.setMockInitialValues({});await ProfilePreferences.instance.bind(null);await ProfilePreferences.instance.bind('fixture-owner');dotenv.loadFromString(envString:'AUDIT_FIXTURE=true');configureDependencies(flavorOverride:'dev');getIt.allowReassignment=true;getIt.registerSingleton<OfflineCache>(FixtureCache());getIt.registerSingleton<AppConfig>(fixtureConfig);api=FixtureApi();getIt.registerSingleton<ApiClient>(api);getIt.registerSingleton<BiometricService>(FixtureBio());getIt.registerSingleton<PushService>(FixturePush());entry=EntrySession(unlocked:true,id:'fixture-owner');router=createRouter(entry.cubit);});
tearDown(()async{router.dispose();await entry.close();await getIt.reset();await ProfilePreferences.instance.bind(null);});
Future<GlobalKey> mount(WidgetTester t,String path)async{await matrix.setupCapture(t,cfg);final key=GlobalKey();router.go(path);await t.pumpWidget(RepaintBoundary(key:key,child:BlocProvider<SessionCubit>.value(value:entry.cubit,child:MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),routerConfig:router,builder:(context,child)=>BondeAppTextScaling(child:child!)))));await t.pumpAndSettle();return key;}
testWidgets('full shell tabs and back',(t)async{final k=await mount(t,'/app/home');await snap(t,k,'home');await lower(t);await snap(t,k,'home-lower');for(final row in [('Wallet','wallet'),('Card','cards'),('Transaction','transactions')]){if(cfg.keyboard>0){router.go('/app/${row.$2}');}else{final tab=find.text(row.$1).last;await t.ensureVisible(tab);await t.tap(tab);}await t.pumpAndSettle();await snap(t,k,row.$2);await lower(t);await snap(t,k,'${row.$2}-lower');}unawaited(router.push<void>('/app/transactions/example-transaction'));await t.pumpAndSettle();await snap(t,k,'pushed-detail');router.pop();await t.pumpAndSettle();await snap(t,k,'back-to-transactions');});
testWidgets('keyboard in full shell',(t)async{final k=await mount(t,'/app/transactions');await snap(t,k,'search-keyboard');await t.enterText(find.byType(TextField).first,'Example');await t.pumpAndSettle();await snap(t,k,'search-keyboard-typed');});
testWidgets('locked destination recovery',(t)async{entry.state=EntrySession.ready(id:'fixture-owner');final k=await mount(t,'/app/transactions/example-transaction/receipt');await snap(t,k,'locked-destination');entry.cubit.unlockPasscode();router.go('/app/home');await t.pumpAndSettle();await snap(t,k,'recovered-destination');});
testWidgets('retained branch account replacement',(t)async{final k=await mount(t,'/app/wallet');api.account='replacement';entry.revision++;entry.state=EntrySession.ready(id:'replacement',unlocked:true);entry.events.add(entry.state);await t.pumpAndSettle();await snap(t,k,'account-replacement');});
testWidgets('unavailable route',(t)async{final k=await mount(t,'/app/unavailable?private=synthetic-example');await snap(t,k,'unavailable-route');});
testWidgets('root text scale',(t)async{final k=await mount(t,'/app/settings');await snap(t,k,'settings-root-scale');await lower(t);await snap(t,k,'settings-root-scale-lower');});
});}}
Future<void> lower(WidgetTester t)async{final f=find.byType(SingleChildScrollView);if(f.evaluate().isNotEmpty){await t.drag(f.last,const Offset(0,-1500));await t.pumpAndSettle();}}
Future<void> snap(WidgetTester t,GlobalKey key,String scene)async{await t.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:30));});await t.pump();await t.runAsync(()async{final im=await(key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio:1);final data=await im.toByteData(format:ui.ImageByteFormat.png);File('$out/${t.view.physicalSize.width.toInt()}x${t.view.physicalSize.height.toInt()}-${t.platformDispatcher.textScaleFactor.toStringAsFixed(1)}-k${t.view.viewInsets.bottom.toInt()}-$scene.png').writeAsBytesSync(data!.buffer.asUint8List());im.dispose();});expect(t.takeException(),isNull);}
