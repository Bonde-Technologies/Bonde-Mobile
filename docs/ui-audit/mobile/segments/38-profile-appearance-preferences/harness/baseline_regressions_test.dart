import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/notifications/push_service.dart';
import 'package:bonde/core/notifications/push_session_sync.dart';
import 'package:bonde/core/services/profile_preferences.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/theme/theme_cubit.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/profile/presentation/profile_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../../../test/helpers/passcode_entry_fakes.dart';
import '../../../../../../test/helpers/preference_fixture.dart';
import '../../../../../../test/helpers/set_design_size.dart';
import '../../../../../../test/features/profile/appearance_preferences_test.dart' as f;
import 'before-settings.dart';
void main(){
 for(final scene in ['failure','draft','push','return']){
 testWidgets('baseline reproduces $scene gap',(t)async{
 SharedPreferences.setMockInitialValues({});await ProfilePreferences.instance.bind(null);await ProfilePreferences.instance.bind('owner');
 final api=PreferenceApi();final session=EntrySession(unlocked:true,id:'owner');final theme=ThemeCubit();final sync=f.PreferenceSync();
 when(sync.start).thenAnswer((_)async{});when(sync.stop).thenAnswer((_)async{});getIt.registerSingleton<ApiClient>(api);getIt.registerSingleton<PushSessionSync>(sync);getIt.registerSingleton<PushService>(f.PreferencePush());
 if(scene=='failure')api.writeError=StateError('offline');if(scene=='push')await ProfilePreferences.instance.local('pushEnabled',false);
 final initial=scene=='return'?'settings':scene=='draft'?'language':scene=='push'?'notifications':'appearance';
 final router=GoRouter(initialLocation:'/app/profile/$initial',routes:[GoRoute(path:'/app/profile/settings',builder:(_,_)=>const SettingsScreen()),GoRoute(path:'/app/profile/language',builder:(_,_)=>const LanguageRegionScreen()),GoRoute(path:'/app/profile/appearance',builder:(_,_)=>const PreferencesScreen(section:'appearance')),GoRoute(path:'/app/profile/notifications',builder:(_,_)=>const PreferencesScreen(section:'notifications'))]);
 addTearDown(()async{await t.pumpWidget(const SizedBox());await t.pump();router.dispose();await theme.close();await session.close();await getIt.reset();await ProfilePreferences.instance.bind(null);});
 setDesignSize(t);await t.pumpWidget(MultiBlocProvider(providers:[BlocProvider<SessionCubit>.value(value:session.cubit),BlocProvider<ThemeCubit>.value(value:theme)],child:MaterialApp.router(theme:BondeTheme.dark(),routerConfig:router)));await t.pumpAndSettle();
 Future<void> tap(String value)async{await t.ensureVisible(find.text(value));await t.pump();await t.tap(find.text(value));await t.pumpAndSettle();}
 if(scene=='failure'){await tap('Light');expect(find.text('Check current settings'),findsNothing);expect(api.writes.length,1);}
 if(scene=='draft'){expect(t.widget<ProfileButton>(find.widgetWithText(ProfileButton,'Save preferences')).onPressed,isNotNull);await tap('Region');await tap('United Kingdom');await tap('Save preferences');expect(api.writes.single.keys.toSet(),{'language','region','dateFormat','timeZone'});}
 if(scene=='push'){final row=find.ancestor(of:find.text('Push notifications'),matching:find.byWidgetPredicate((w) => w.runtimeType.toString() == 'ProfileTile'));await t.tap(find.descendant(of:row,matching:find.byWidgetPredicate((w) => w.runtimeType.toString() == 'ProfileSwitch')));await t.pumpAndSettle();expect(ProfilePreferences.instance.value['pushEnabled'],true);}
 if(scene=='return'){await tap('Language & region');await tap('Region');await tap('United Kingdom');await tap('Save preferences');router.pop();await t.pumpAndSettle();expect(find.text('English · NG'),findsOneWidget);expect(api.preferences['region'],'GB');}
 });}
}
