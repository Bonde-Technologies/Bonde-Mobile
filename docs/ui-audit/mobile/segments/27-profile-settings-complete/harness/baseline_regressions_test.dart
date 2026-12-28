import 'dart:async';
import 'package:bonde/core/models/session_state.dart';
import 'package:bonde/features/passcode/data/passcode_repository.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/profile_preferences.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/theme/theme_cubit.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'before/lib/features/profile/presentation/profile_screen.dart';
import 'before/lib/features/profile/presentation/profile_widgets.dart';
import 'before/lib/features/profile/presentation/settings_screens.dart';
import 'before/lib/features/profile/presentation/security_screens.dart';
import 'before/lib/features/profile/presentation/saved_addresses_screen.dart';
import 'before/lib/features/profile/presentation/plan_screens.dart';
import 'before/lib/features/profile/presentation/billing_screens.dart';
import 'before/lib/features/profile/presentation/purchase_screen.dart';
import 'before/lib/features/profile/presentation/support_screens.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../../entry_audit_test.dart' as entry;
import '../../../../../../test/helpers/passcode_entry_fakes.dart';
class Passcodes extends Mock implements PasscodeRepository {}
class Api extends Mock implements ApiClient {}
class Bio extends Mock implements BiometricService {}
class Session extends Mock implements SessionCubit {}
void main(){ late Api api; late Map<String,dynamic> profile,catalog,summary; late bool changed;
 setUp(() async {
  SharedPreferences.setMockInitialValues({});
  await ProfilePreferences.instance.bind(null); await ProfilePreferences.instance.bind('audit-owner');
  profile={'id':'audit-owner','fullName':'Audit User','email':'audit@example.com','phone':'+2348012345678','phoneVerified':true,'identityVerified':false};
  catalog={'free':{'welcomeCredits':100},'premium':{'id':'premium-monthly','amount':'6000.00','credits':8000},'annual':{'id':'premium-annual','amount':'72000.00','credits':96000,'monthlyCredits':8000},'packs':[{'id':'pack-10','amount':'5000.00','credits':10},{'id':'pack-50','amount':'6000.00','credits':50},{'id':'pack-60','amount':'6500.00','credits':60},{'id':'pack-70','amount':'7000.00','credits':70}],'billingEnabled':true,'methods':{'wallet':true,'card':true,'bankTransfer':true},'legal':{'terms':'https://example.com/terms','privacy':'https://example.com/privacy','refund':'https://example.com/refund'}};
  summary={'welcomeAllowance':100,'renewalRequiresReview':false,'plan':'PREMIUM','billingEmail':'audit@example.com','periodEnd':'2027-01-26T10:00:00Z','cancelAtPeriodEnd':false,'activeCardLimit':15,'credits':{'welcome':0,'plan':6420,'purchased':0,'granted':8000,'used':1580,'total':6420}};
  changed=false; api=Api(); getIt.registerSingleton<ApiClient>(api);
  final bio=Bio();when(()=>bio.isBiometricEnabled()).thenAnswer((_)async=>false);when(()=>bio.isBiometricAvailable()).thenAnswer((_)async=>true); getIt.registerSingleton<BiometricService>(bio);
  PackageInfo.setMockInitialValues(appName:'Bonde',packageName:'com.audit.bonde',version:'1.0.0',buildNumber:'1',buildSignature:'audit');
  when(()=>api.get<dynamic>(any())).thenAnswer((i)async{final path=i.positionalArguments.first as String;return Response<dynamic>(requestOptions:RequestOptions(path:path),data:switch(path){
   '/profile'=>{...profile}, '/billing/catalog'=>catalog,'/billing/summary'=>summary,
   '/profile/preferences'=>{'theme':'dark','hideBalances':false,'language':'en','region':'NG','dateFormat':'dd MMM yyyy','timezone':'device','autoLockSeconds':60},
   '/auth/sessions'=>{'sessions':[{'id':'current','current':true,'userAgent':'Bonde/1.0 (iPhone; iOS 18)'},{'id':'other','current':false,'userAgent':'Bonde/1.0 (Infinix; Android 14)','lastUsedAt':'2026-12-24T10:00:00Z'}]},
   '/profile/addresses'=>[{'id':'address1','recipientName':'Audit User','recipientPhone':'+2348012345678','street':'14 Example Street','city':'Ikorodu','region':'Lagos','lga':'Ikorodu','country':'NG','isDefault':true}],
   '/profile/support'=> <dynamic>[], '/billing/history'=> <dynamic>[], _=><String,dynamic>{}});});
  when(()=>api.patch<dynamic>(any(),data:any(named:'data'))).thenAnswer((i)async{if(i.positionalArguments.first=='/profile'){changed=true;profile={...profile,...(i.namedArguments[#data] as Map<String,dynamic>),'phoneVerified':false};}return Response<dynamic>(requestOptions:RequestOptions(path:'audit'),data:<String,dynamic>{});});
 });
 tearDown(()async{await getIt.reset();await ProfilePreferences.instance.bind(null);});
 Future<GlobalKey> mount(WidgetTester t,Widget screen)async{await entry.setup(t);final key=GlobalKey();await t.pumpWidget(RepaintBoundary(key:key,child:BlocProvider(create:(_)=>ThemeCubit(),child:MaterialApp(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),home:screen))));await t.pumpAndSettle();return key;}
 Future<void> lower(WidgetTester t,GlobalKey k,String name)async{await t.drag(find.byType(SingleChildScrollView).first,const Offset(0,-600));await entry.capture(t,k,name);}
 testWidgets('billing unavailable notice still leaves wallet Pay enabled',(t)async{catalog['billingEnabled']=false;final k=await mount(t,const PurchaseScreen(productId:'pack-50'));await t.tap(find.text('Bonde wallet').last);await t.pumpAndSettle();final pay=find.byWidgetPredicate((w)=>w is BondeButton && w.label.startsWith('Pay '));expect(pay,findsOneWidget);expect(t.widget<BondeButton>(pay).onPressed,isNotNull);expect(find.text('Payments are temporarily unavailable. No charge will be made.'),findsOneWidget);verifyNever(()=>api.post<dynamic>(any(),data:any(named:'data')));}); testWidgets('annual notice contradicts dynamic monthly allowance',(t)async{final k=await mount(t,const PlanScreen());await t.tap(find.text('Annual billing'));await t.pumpAndSettle();expect(find.textContaining('100 AI credits'),findsOneWidget);}); testWidgets('verified old phone change skips new number verification',(t)async{await entry.setup(t);final session=Session();when(()=>session.stream).thenAnswer((_)=>const Stream<SessionState>.empty());when(()=>session.refreshProfileNow()).thenAnswer((_)async{});final k=GlobalKey();final router=GoRouter(initialLocation:'/edit',routes:[GoRoute(path:'/edit',builder:(_,__)=>const ProfileScreen(edit:true)),GoRoute(path:AppRoutes.phoneVerification,builder:(_,__)=>const Scaffold(body:Text('NEW PHONE VERIFICATION')))]);addTearDown(router.dispose);await t.pumpWidget(RepaintBoundary(key:k,child:BlocProvider<SessionCubit>.value(value:session,child:MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),routerConfig:router))));await t.pumpAndSettle();await t.tap(find.text('Phone number'));await t.pumpAndSettle();await t.enterText(find.byType(TextField).last,'+2348098765432');await t.pump();await t.tap(find.text('Save changes'));await t.pumpAndSettle();expect(changed,isTrue);expect(profile['phoneVerified'],false);verify(()=>session.refreshProfileNow()).called(1);expect(find.text('NEW PHONE VERIFICATION'),findsNothing);});
 testWidgets('archived private profile response renders after account replacement',(t)async{
  await entry.setup(t);final owner=EntrySession(unlocked:true,id:'audit-owner');addTearDown(owner.close);
  final gate=Completer<Response<dynamic>>();when(()=>api.get<dynamic>('/profile')).thenAnswer((_)=>gate.future);
  await t.pumpWidget(BlocProvider<SessionCubit>.value(value:owner.cubit,child:MaterialApp(theme:BondeTheme.dark(),home:ProfilePage(title:'Private',load:(r)=>r.get('/profile'),builder:(_,p,__,___)=>Text('${p['fullName']}')))));
  await t.pump();owner.replace(id:'other');gate.complete(Response<dynamic>(requestOptions:RequestOptions(),data:profile));await t.pumpAndSettle();expect(find.text('Audit User'),findsOneWidget);
 });
}