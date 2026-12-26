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
import 'package:bonde/features/profile/presentation/profile_screen.dart';
import 'package:bonde/features/profile/presentation/profile_widgets.dart';
import 'package:bonde/features/profile/presentation/settings_screens.dart';
import 'package:bonde/features/profile/presentation/security_screens.dart';
import 'package:bonde/features/profile/presentation/saved_addresses_screen.dart';
import 'package:bonde/features/profile/presentation/plan_screens.dart';
import 'package:bonde/features/profile/presentation/billing_screens.dart';
import 'package:bonde/features/profile/presentation/purchase_screen.dart';
import 'package:bonde/features/profile/presentation/support_screens.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'entry_audit_test.dart' as entry;
class Passcodes extends Mock implements PasscodeRepository {}
class Api extends Mock implements ApiClient {}
class Bio extends Mock implements BiometricService {}
class Session extends Mock implements SessionCubit {}
void main(){
 late Api api; late Map<String,dynamic> profile,catalog,summary; late bool changed;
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
 final pages=<String,Widget>{'profile':const ProfileScreen(),'personal':const ProfileScreen(edit:true),'settings':const SettingsScreen(),'security':const SecurityScreen(),'password':const PasswordScreen(),'passcode-old':const ChangePasscodeScreen(),'sessions':const SessionsScreen(),'notifications':const PreferencesScreen(section:'notifications'),'appearance':const PreferencesScreen(section:'appearance'),'language':const LanguageRegionScreen(),'addresses':const SavedAddressesScreen(),'plan':const PlanScreen(),'upgrade':const UpgradeScreen(),'billing':const BillingScreen(),'credits':const CreditsScreen(),'packs':const CreditPacksScreen(),'purchase-credits':const PurchaseScreen(productId:'pack-50'),'purchase-premium':const PurchaseScreen(productId:'premium-monthly',consent:true),'help':const SupportScreen(),'about':const AboutScreen()};
 for(final page in pages.entries){testWidgets('capture Profile Settings ${page.key}',(t)async{final k=await mount(t,page.value);await entry.capture(t,k,'profile-${page.key}');if(['profile','security','notifications','plan','billing','help','about'].contains(page.key))await lower(t,k,'profile-${page.key}-lower');});}
 testWidgets('capture name sheet',(t)async{final k=await mount(t,const ProfileScreen(edit:true));await t.tap(find.text('Full name'));await entry.capture(t,k,'profile-edit-name');});
 testWidgets('capture add address sheet',(t)async{final k=await mount(t,const SavedAddressesScreen());await t.tap(find.text('Add new address'));await entry.capture(t,k,'profile-address-add');});
 testWidgets('capture contact support sheet without sending',(t)async{final k=await mount(t,const SupportScreen());await t.ensureVisible(find.text('Contact support'));await t.tap(find.text('Contact support'));await entry.capture(t,k,'profile-support-form');});
 testWidgets('billing unavailable notice still leaves wallet Pay enabled',(t)async{catalog['billingEnabled']=false;final k=await mount(t,const PurchaseScreen(productId:'pack-50'));await t.tap(find.text('Bonde wallet').last);await t.pumpAndSettle();final pay=find.byWidgetPredicate((w)=>w is BondeButton && w.label.startsWith('Pay '));expect(pay,findsOneWidget);expect(t.widget<BondeButton>(pay).onPressed,isNotNull);expect(find.text('Payments are temporarily unavailable. No charge will be made.'),findsOneWidget);await lower(t,k,'profile-billing-disabled-pay-enabled');verifyNever(()=>api.post<dynamic>(any(),data:any(named:'data')));});
 testWidgets('annual notice contradicts dynamic monthly allowance',(t)async{final k=await mount(t,const PlanScreen());await t.tap(find.text('Annual billing'));await t.pumpAndSettle();expect(find.textContaining('100 AI credits'),findsOneWidget);await entry.capture(t,k,'profile-plan-annual');await lower(t,k,'profile-plan-annual-lower');});
 testWidgets('verified old phone change skips new number verification',(t)async{await entry.setup(t);final session=Session();when(()=>session.stream).thenAnswer((_)=>const Stream<SessionState>.empty());when(()=>session.refreshProfileNow()).thenAnswer((_)async{});final k=GlobalKey();final router=GoRouter(initialLocation:'/edit',routes:[GoRoute(path:'/edit',builder:(_,__)=>const ProfileScreen(edit:true)),GoRoute(path:AppRoutes.phoneVerification,builder:(_,__)=>const Scaffold(body:Text('NEW PHONE VERIFICATION')))]);addTearDown(router.dispose);await t.pumpWidget(RepaintBoundary(key:k,child:BlocProvider<SessionCubit>.value(value:session,child:MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),routerConfig:router))));await t.pumpAndSettle();await t.tap(find.text('Phone number'));await t.pumpAndSettle();await t.enterText(find.byType(TextField).last,'+2348098765432');await t.pump();await t.tap(find.text('Save changes'));await t.pumpAndSettle();expect(changed,isTrue);expect(profile['phoneVerified'],false);verify(()=>session.refreshProfileNow()).called(1);expect(find.text('NEW PHONE VERIFICATION'),findsNothing);await entry.capture(t,k,'profile-phone-changed-no-verification');});
 testWidgets('capture auto lock choices',(t)async{final k=await mount(t,const SecurityScreen());await t.tap(find.text('Auto-lock'));await entry.capture(t,k,'profile-auto-lock');});
 testWidgets('capture new and confirm passcode without updating',(t)async{final repo=Passcodes();when(()=>repo.validate('1234')).thenAnswer((_)async{});getIt.registerSingleton<PasscodeRepository>(repo);final k=await mount(t,const ChangePasscodeScreen());for(final digit in ['1','2','3','4']){await t.tap(find.text(digit));await t.pump();}await entry.capture(t,k,'profile-passcode-new');for(final digit in ['4','3','2','1']){await t.tap(find.text(digit));await t.pump();}await entry.capture(t,k,'profile-passcode-confirm');verifyNever(()=>repo.update(currentPasscode:any(named:'currentPasscode'),newPasscode:any(named:'newPasscode')));});
 testWidgets('capture address menu edit and delete confirmation without mutating',(t)async{final k=await mount(t,const SavedAddressesScreen());await t.tap(find.byIcon(Icons.more_horiz));await entry.capture(t,k,'profile-address-menu');await t.tap(find.text('Edit'));await entry.capture(t,k,'profile-address-edit');await t.tapAt(const Offset(10,120));await t.pumpAndSettle();if(find.text('Update Address').evaluate().isNotEmpty){Navigator.of(t.element(find.text('Update Address'))).pop();await t.pumpAndSettle();}await t.tap(find.byIcon(Icons.more_horiz));await t.pumpAndSettle();await t.tap(find.text('Delete'));await entry.capture(t,k,'profile-address-delete-confirm');});
 testWidgets('capture account signout and deletion confirmations without confirming',(t)async{final k=await mount(t,const ProfileScreen());await t.ensureVisible(find.text('Sign out'));await t.tap(find.text('Sign out'));await entry.capture(t,k,'profile-signout-confirm');Navigator.of(t.element(find.text('Log out').last)).pop();await t.pumpAndSettle();await t.ensureVisible(find.text('Delete account'));await t.tap(find.text('Delete account'));await entry.capture(t,k,'profile-deletion-confirm');});

 testWidgets('capture repository catalog allowances',(t)async{catalog['free']={'welcomeCredits':10};(catalog['premium'] as Map)['credits']=100;summary['welcomeAllowance']=10;summary['plan']='FREE';final k=await mount(t,const PlanScreen());await entry.capture(t,k,'profile-plan-repository-catalog');await lower(t,k,'profile-plan-repository-catalog-lower');});
 for(final product in ['pack-50','premium-monthly']){for(final status in ['SUCCESS','FAIL']){testWidgets('capture restored $product $status result without paying',(t)async{await ProfilePreferences.instance.local('purchase.$product',{'key':'synthetic-audit-key','id':'audit-order','method':'WALLET'});when(()=>api.get<dynamic>('/billing/orders/audit-order')).thenAnswer((_)async=>Response<dynamic>(requestOptions:RequestOptions(path:'/billing/orders/audit-order'),data:{'id':'audit-order','productId':product,'productName':'Audit product','status':status,'amount':'6000.00','credits':product=='pack-50'?50:8000,'paymentMethod':'WALLET','transactionId':'audit-transaction'}));final k=await mount(t,PurchaseScreen(productId:product,consent:product.startsWith('premium')));await entry.capture(t,k,'profile-result-$product-$status');verifyNever(()=>api.post<dynamic>(any(),data:any(named:'data')));});}}

}
