import '../../../../39-consolidated-final-mobile-fix/harness/sweep/capture_fonts.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/notifications/push_service.dart';
import 'package:bonde/core/notifications/push_session_sync.dart';
import 'package:bonde/core/services/profile_preferences.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/theme/theme_cubit.dart';
import 'package:bonde/core/widgets/bonde_back_button.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/profile/presentation/settings_screens.dart' as current;
import 'package:bonde/features/profile/presentation/profile_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../../../../../test/helpers/passcode_entry_fakes.dart';
import '../../../../../../../../test/helpers/preference_fixture.dart';
import '../../../../../../../../test/features/profile/appearance_preferences_test.dart' as f;
import '../../../../32-standalone-frame-reconciliation/harness/captures_test.dart' as c;
import '../../../../38-profile-appearance-preferences/harness/before-settings.dart' as old;
const phase=String.fromEnvironment('PHASE',defaultValue:'after');
const out='docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/38-profile-appearance-preferences/$phase';
Future<void> tap(WidgetTester t,String text)async{
 final finder=find.text(text);await t.ensureVisible(finder);await t.pump();await t.tap(finder);await t.pumpAndSettle();
}
Future<void> snap(WidgetTester t,GlobalKey key,String name)async{
 await t.runAsync(()=>Future<void>.delayed(const Duration(milliseconds:35)));await t.pump();
 await t.runAsync(()async{final im=await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio:1);final bytes=await im.toByteData(format:ui.ImageByteFormat.png);File('$out/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());im.dispose();});expect(t.takeException(),isNull);
}
void main(){ setUpAll(loadFallbackFont);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/38-profile-appearance-preferences/after').createSync(recursive:true);
 WidgetController.hitTestWarningShouldBeFatal=true;
 for(final cfg in c.configs){for(final scene in ['appearance','light','save-error','notifications','push-denied','language','language-edited','language-saved','timezone-sheet','return','language-light','notifications-light','settings-light']){
 testWidgets('${cfg.name} $scene',(t)async{
 SharedPreferences.setMockInitialValues({});await ProfilePreferences.instance.bind(null);await ProfilePreferences.instance.bind('owner');
 final api=PreferenceApi();final session=EntrySession(unlocked:true,id:'owner');final theme=ThemeCubit();final push=f.PreferencePush();final sync=f.PreferenceSync();
 when(push.checkPermission).thenAnswer((_)async=>false);when(sync.start).thenAnswer((_)async{});when(sync.stop).thenAnswer((_)async{});when(()=>sync.registered).thenReturn(false);when(()=>sync.removalUnconfirmed).thenReturn(false);
 getIt.registerSingleton<ApiClient>(api);getIt.registerSingleton<PushService>(push);getIt.registerSingleton<PushSessionSync>(sync);
 if(scene.endsWith('-light')) { api.preferences['theme']='light'; theme.setLight(); }
 if(scene=='push-denied')await ProfilePreferences.instance.local('pushEnabled',false);
 if(scene=='save-error')api.writeError=StateError('synthetic failure');
 Widget appearance()=>phase=='before'?const old.PreferencesScreen(section:'appearance'):const current.PreferencesScreen(section:'appearance');
 Widget notifications()=>phase=='before'?const old.PreferencesScreen(section:'notifications'):const current.PreferencesScreen(section:'notifications');
 Widget language()=>phase=='before'?const old.LanguageRegionScreen():const current.LanguageRegionScreen();
 Widget settings()=>phase=='before'?const old.SettingsScreen():const current.SettingsScreen();
 final initial=scene.endsWith('-light')?scene.replaceAll('-light',''):scene=='return'?'settings':['notifications','push-denied'].contains(scene)?'notifications':['language','language-edited','language-saved','timezone-sheet'].contains(scene)?'language':'appearance';
 final router=GoRouter(initialLocation:'/app/profile/$initial',routes:[GoRoute(path:'/app/profile/settings',builder:(_,_)=>settings()),GoRoute(path:'/app/profile/language',builder:(_,_)=>language()),GoRoute(path:'/app/profile/notifications',builder:(_,_)=>notifications()),GoRoute(path:'/app/profile/appearance',builder:(_,_)=>appearance())]);
 addTearDown(()async{await t.pumpWidget(const SizedBox());await t.pump();router.dispose();await theme.close();await session.close();await getIt.reset();await ProfilePreferences.instance.bind(null);});
 await c.setupCapture(t,cfg);final key=GlobalKey();
 await t.pumpWidget(RepaintBoundary(key:key,child:MultiBlocProvider(providers:[BlocProvider<SessionCubit>.value(value:session.cubit),BlocProvider<ThemeCubit>.value(value:theme)],child:BlocBuilder<ThemeCubit,ThemeMode>(builder:(_,mode)=>MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.light(),darkTheme:BondeTheme.dark(),themeMode:mode,routerConfig:router)))));await t.pumpAndSettle();
 if(scene=='light'||scene=='save-error')await tap(t,'Light');
 if(scene=='push-denied'){
 final row=find.ancestor(of:find.text('Push notifications'),matching:find.byWidgetPredicate((w) => w.runtimeType.toString() == 'ProfileTile'));final toggle=find.descendant(of:row,matching:find.byWidgetPredicate((w) => w.runtimeType.toString() == 'ProfileSwitch'));await t.ensureVisible(toggle);await t.pump();await t.tap(toggle);await t.pumpAndSettle();
 }
 if(scene=='return')await tap(t,'Language & region');
 if(['language-edited','language-saved','return'].contains(scene)){await tap(t,'Region');await tap(t,'United Kingdom');}
 if(['language-saved','return'].contains(scene))await tap(t,'Save preferences');
 if(scene=='return'){await t.tap(find.byType(BondeBackButton));await t.pumpAndSettle();}
 if(scene=='timezone-sheet')await tap(t,'Time zone');
 if(scene!='timezone-sheet'){
 final scroll=find.byType(Scrollable).last;
 if(scroll.evaluate().isNotEmpty){t.state<ScrollableState>(scroll).position.jumpTo(0);await t.pump();}
 }
 await snap(t,key,'${cfg.name}-$scene');
 });}}
}
