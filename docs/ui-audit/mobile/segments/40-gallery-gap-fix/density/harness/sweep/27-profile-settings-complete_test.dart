import '../../../../39-consolidated-final-mobile-fix/harness/sweep/capture_fonts.dart';
import 'package:bonde/features/profile/presentation/email_screen.dart';
import 'package:bonde/features/profile/presentation/payment_method_screens.dart';
import 'package:bonde/features/profile/presentation/approval_settings_screen.dart';
import 'package:bonde/features/profile/presentation/card_funding_limit_screen.dart';
import 'package:bonde/core/errors/api_failure.dart';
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
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import '../../../../../../../../test/helpers/passcode_entry_fakes.dart';
import '../../../../../../../../test/helpers/biometric_enrollment_fakes.dart';
import '../../../../21-ai-complete/harness/capture_before_test.dart' as matrix;
class Passcodes extends Mock implements PasscodeRepository {}
class Api extends Mock implements ApiClient {}
class Bio extends Mock implements BiometricService {}
class Session extends Mock implements SessionCubit {}

const out='docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/27-profile-settings-complete/after';
void main(){ setUpAll(loadFallbackFont);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/27-profile-settings-complete/after').createSync(recursive:true);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/27-profile-settings-complete/before').createSync(recursive:true);setUpAll(()=>registerFallbackValue(CancelToken()));WidgetController.hitTestWarningShouldBeFatal=true;for(final cfg in matrix.configs){group(cfg.name,(){ late Api api; late Map<String,dynamic> profile,catalog,summary; late bool changed; late EntrySession owner;
 setUp(() async {
  owner=EntrySession(unlocked:true,id:"audit-owner"); SharedPreferences.setMockInitialValues({});
  await ProfilePreferences.instance.bind(null); await ProfilePreferences.instance.bind('audit-owner');
  profile={'id':'audit-owner','fullName':'Audit User','username':'audituser','email':'audit@example.com','phone':'+2348012345678','phoneVerified':true,'identityVerified':false};
  catalog={'free':{'welcomeCredits':10},'premium':{'id':'premium-monthly','amount':'6000.00','credits':100},'annual':{'id':'premium-annual','amount':'72000.00','credits':96000,'monthlyCredits':100},'packs':[{'id':'pack-10','amount':'5000.00','credits':10},{'id':'pack-50','amount':'6000.00','credits':50},{'id':'pack-60','amount':'6500.00','credits':60},{'id':'pack-70','amount':'7000.00','credits':70}],'billingEnabled':true,'methods':{'wallet':true,'card':false,'bankTransfer':true},'legal':{'terms':'https://example.com/terms','privacy':'https://example.com/privacy','refund':'https://example.com/refund'}};
  summary={'welcomeAllowance':10,'renewalRequiresReview':false,'plan':'PREMIUM','billingEmail':'audit@example.com','periodEnd':'2027-01-26T10:00:00Z','cancelAtPeriodEnd':false,'activeCardLimit':15,'credits':{'welcome':0,'plan':6420,'purchased':0,'granted':8000,'used':1580,'total':6420}};
  changed=false; api=Api(); getIt.registerSingleton<ApiClient>(api);
  final bio=Bio();when(()=>bio.isBiometricEnabled()).thenAnswer((_)async=>false);when(()=>bio.isBiometricAvailable()).thenAnswer((_)async=>true); getIt.registerSingleton<BiometricService>(bio);
  PackageInfo.setMockInitialValues(appName:'Bonde',packageName:'com.audit.bonde',version:'1.0.0',buildNumber:'1',buildSignature:'audit');
  when(()=>api.get<dynamic>(any())).thenAnswer((i)async{final path=i.positionalArguments.first as String;return Response<dynamic>(requestOptions:RequestOptions(path:path),data:switch(path){
   '/wallet'=>{'balance':'11200.00','currency':'NGN'},
   '/thresholds?pageSize=100'=>{'items':<dynamic>[]},
   '/finance/card-funding-limit'=>{'limit':'50000.00','currency':'NGN'},
   '/profile/support/sample-ticket'=>{'id':'sample-ticket','subject':'Example request','status':'OPEN','messages':[{'role':'USER','body':'I need help checking a pending purchase.','createdAt':'2026-12-27T10:00:00Z'},{'role':'SUPPORT','body':'Please keep the purchase pending while its status is checked.','createdAt':'2026-12-27T11:00:00Z'}]},
   '/profile'=>{...profile}, '/billing/catalog'=>catalog,'/billing/summary'=>summary,
   '/profile/preferences'=>{'theme':'dark','hideBalances':false,'language':'en','region':'NG','dateFormat':'dd MMM yyyy','timeZone':'device','autoLockSeconds':60},
   '/auth/sessions'=>{'sessions':[{'id':'current','current':true,'userAgent':'Bonde/1.0 (iPhone; iOS 18)'},{'id':'other','current':false,'userAgent':'Bonde/1.0 (Infinix; Android 14)','lastUsedAt':'2026-12-24T10:00:00Z'}]},
   '/profile/addresses'=>[{'id':'address1','recipientName':'Audit User','recipientPhone':'+2348012345678','street':'14 Example Street','city':'Ikorodu','region':'Lagos','lga':'Ikorodu','country':'NG','isDefault':true}],
   '/profile/support'=> <dynamic>[], '/billing/history'=> <dynamic>[], _=><String,dynamic>{}});});
  when(()=>api.patch<dynamic>(any(),data:any(named:'data'))).thenAnswer((i)async{if(i.positionalArguments.first=='/profile'){changed=true;profile={...profile,...(i.namedArguments[#data] as Map<String,dynamic>),'phoneVerified':false};}return Response<dynamic>(requestOptions:RequestOptions(path:'audit'),data:<String,dynamic>{});});
 });
 tearDown(()async{await owner.close();await getIt.reset();await ProfilePreferences.instance.bind(null);});

Future<GlobalKey> mount(WidgetTester t,Widget screen,{bool settle=true})async{await matrix.setupCapture(t,cfg);final key=GlobalKey();await t.pumpWidget(RepaintBoundary(key:key,child:BlocProvider<SessionCubit>.value(value:owner.cubit,child:BlocProvider(create:(_)=>ThemeCubit(),child:MaterialApp(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),home:screen)))));if(settle){await t.pumpAndSettle();}else{await t.pump(const Duration(milliseconds:200));}return key;}
 final pages=<String,Widget>{'email':const EmailScreen(),'payment-methods':const BillingPaymentMethodsScreen(),'billing-history':const BillingHistoryScreen(),'support-ticket':const SupportTicketScreen(id:'sample-ticket'),'purchase-rules':const ApprovalSettingsScreen(),'funding-limit':const CardFundingLimitScreen(),'profile':const ProfileScreen(),'personal':const ProfileScreen(edit:true),'settings':const SettingsScreen(),'security':Builder(builder:(context)=>SecurityScreen(enrollment:testEnrollment(getIt<BiometricService>(),api))),'password':const PasswordScreen(),'passcode-old':const ChangePasscodeScreen(),'sessions':const SessionsScreen(),'notifications':const PreferencesScreen(section:'notifications'),'appearance':const PreferencesScreen(section:'appearance'),'language':const LanguageRegionScreen(),'addresses':const SavedAddressesScreen(),'plan':const PlanScreen(),'upgrade':const UpgradeScreen(),'billing':const BillingScreen(),'credits':const CreditsScreen(),'packs':const CreditPacksScreen(),'purchase-credits':const PurchaseScreen(productId:'pack-50'),'purchase-premium':const PurchaseScreen(productId:'premium-monthly',consent:true),'help':const SupportScreen(),'about':const AboutScreen()};

for(final page in pages.entries){testWidgets('screen ${page.key}',(t)async{final k=await mount(t,page.value);await snap(t,k,page.key);await lower(t);await snap(t,k,'${page.key}-lower');});}

for(final mode in ['empty-addresses','error','loading','light']){testWidgets('operational $mode',(t)async{
 if(mode=='empty-addresses')when(()=>api.get<dynamic>('/profile/addresses')).thenAnswer((_)async=>Response<dynamic>(requestOptions:RequestOptions(),data:<dynamic>[]));
 if(mode=='error')when(()=>api.get<dynamic>('/profile')).thenThrow(const ApiFailure(kind:FailureKind.network,message:'Unable to load your profile. Check your connection and try again.'));
 if(mode=='loading')when(()=>api.get<dynamic>('/profile')).thenAnswer((_)=>Completer<Response<dynamic>>().future);
 final k=await mount(t,mode=='empty-addresses'?const SavedAddressesScreen():mode=='light'?Theme(data:BondeTheme.light(),child:const SettingsScreen()):const ProfileScreen(edit:true),settle:mode!='loading');
 await snap(t,k,mode);if(mode!='loading'){await lower(t);await snap(t,k,'$mode-lower');}
});}
testWidgets('auto-lock picker',(t)async{final k=await mount(t,SecurityScreen(enrollment:testEnrollment(getIt<BiometricService>(),api)));await reveal(t,find.text('Auto-lock'));await t.tap(find.text('Auto-lock'));await t.pumpAndSettle();await snap(t,k,'auto-lock');await lower(t);await snap(t,k,'auto-lock-lower');});
testWidgets('address menu and edit',(t)async{final k=await mount(t,const SavedAddressesScreen());await reveal(t,find.byIcon(Icons.more_horiz));await t.tap(find.byIcon(Icons.more_horiz));await t.pumpAndSettle();await snap(t,k,'address-menu');await t.tap(find.text('Edit'));await t.pumpAndSettle();await snap(t,k,'address-edit');await lower(t);await snap(t,k,'address-edit-actions');});


testWidgets('new and confirm passcode',(t)async{final repo=Passcodes();when(()=>repo.validate('1234',cancelToken:any(named:'cancelToken'))).thenAnswer((_)async{});getIt.registerSingleton<PasscodeRepository>(repo);final k=await mount(t,const ChangePasscodeScreen());for(final digit in ['1','2','3','4']){await reveal(t,find.text(digit));await t.tap(find.text(digit));await t.pumpAndSettle();}await snap(t,k,'passcode-new');for(final digit in ['4','3','2','1']){await reveal(t,find.text(digit));await t.tap(find.text(digit));await t.pumpAndSettle();}await snap(t,k,'passcode-confirm');});
for(final choice in ['Region','Date format','Time zone']){testWidgets('picker $choice',(t)async{final k=await mount(t,const LanguageRegionScreen());await reveal(t,find.text(choice));await t.tap(find.text(choice));await t.pumpAndSettle();await snap(t,k,'picker-${choice.toLowerCase().replaceAll(' ','-')}');await lower(t);await snap(t,k,'picker-${choice.toLowerCase().replaceAll(' ','-')}-actions');});}
testWidgets('address removal confirmation',(t)async{final k=await mount(t,const SavedAddressesScreen());await reveal(t,find.byIcon(Icons.more_horiz));await t.tap(find.byIcon(Icons.more_horiz));await t.pumpAndSettle();await t.tap(find.text('Delete'));await t.pumpAndSettle();await snap(t,k,'address-delete');await lower(t);await snap(t,k,'address-delete-actions');});
for(final mode in ['billing-disabled','pending-transfer','invalid-order']){testWidgets('purchase $mode',(t)async{
 if(mode=='billing-disabled')catalog['billingEnabled']=false;
 if(mode=='pending-transfer')(catalog['methods'] as Map)['bankTransfer']=true;
 await ProfilePreferences.instance.local('purchase.pack-50',{'key':'audit-purchase-key','id':mode=='billing-disabled'?null:'audit-order','method':mode=='pending-transfer'?'BANK_TRANSFER':'WALLET'});
 when(()=>api.get<dynamic>('/billing/orders/audit-order')).thenAnswer((_)async=>Response<dynamic>(requestOptions:RequestOptions(),data:{'id':'audit-order','productId':mode=='invalid-order'?'different-product':'pack-50','status':'PENDING','amount':'6000.00','credits':50,'paymentMethod':mode=='pending-transfer'?'BANK_TRANSFER':'WALLET'}));
 final k=await mount(t,const PurchaseScreen(productId:'pack-50'));await snap(t,k,mode);await lower(t);await snap(t,k,'$mode-actions');verifyNever(()=>api.post<dynamic>(any(),data:any(named:'data')));
 });}

for(final item in [('name','Full name'),('phone','Phone number')]){testWidgets('edit ${item.$1}',(t)async{final k=await mount(t,const ProfileScreen(edit:true));await reveal(t,find.text(item.$2));await t.tap(find.text(item.$2));await t.pumpAndSettle();await snap(t,k,'edit-${item.$1}');await lower(t);await snap(t,k,'edit-${item.$1}-actions');});}
testWidgets('add address',(t)async{final k=await mount(t,const SavedAddressesScreen());await reveal(t,find.text('Add new address'));await t.tap(find.text('Add new address'));await t.pumpAndSettle();await snap(t,k,'address-add');await lower(t);await snap(t,k,'address-add-actions');});
testWidgets('support form',(t)async{final k=await mount(t,const SupportScreen());await reveal(t,find.text('Contact support'));await t.tap(find.text('Contact support'));await t.pumpAndSettle();await snap(t,k,'support-form');await lower(t);await snap(t,k,'support-form-actions');});
testWidgets('annual plan',(t)async{final k=await mount(t,const PlanScreen());await reveal(t,find.text('Annual billing'));await t.tap(find.text('Annual billing'));await t.pumpAndSettle();await snap(t,k,'plan-annual');await lower(t);await snap(t,k,'plan-annual-lower');});
for(final label in ['Sign out','Delete account']){testWidgets('confirm $label',(t)async{final k=await mount(t,const ProfileScreen());await reveal(t,find.text(label));await t.tap(find.text(label));await t.pumpAndSettle();await snap(t,k,label=='Sign out'?'logout-confirm':'delete-confirm');await lower(t);await snap(t,k,label=='Sign out'?'logout-actions':'delete-actions');});}
for(final product in ['pack-50','premium-monthly']){for(final status in ['SUCCESS','FAIL']){testWidgets('result $product $status',(t)async{await ProfilePreferences.instance.local('purchase.$product',{'key':'synthetic-audit-key','id':'audit-order','method':'WALLET'});when(()=>api.get<dynamic>('/billing/orders/audit-order')).thenAnswer((_)async=>Response<dynamic>(requestOptions:RequestOptions(path:'/billing/orders/audit-order'),data:{'id':'audit-order','productId':product,'productName':'Audit product','status':status,'amount':'6000.00','credits':product=='pack-50'?50:100,'paymentMethod':'WALLET','transactionId':'audit-transaction'}));final k=await mount(t,PurchaseScreen(productId:product,consent:product.startsWith('premium')));await snap(t,k,'result-$product-$status');await lower(t);await snap(t,k,'result-$product-$status-actions');verifyNever(()=>api.post<dynamic>(any(),data:any(named:'data')));});}}
});}}

Future<void> lower(WidgetTester t)async{final f=find.byType(SingleChildScrollView);if(f.evaluate().isNotEmpty){await t.drag(f.last,const Offset(0,-1800));await t.pumpAndSettle();}}
Future<void> reveal(WidgetTester t,Finder f)async{if(f.evaluate().isEmpty)await t.scrollUntilVisible(f,150,scrollable:find.byType(Scrollable).last);await t.ensureVisible(f);await t.pumpAndSettle();}
Future<void> snap(WidgetTester t,GlobalKey key,String scene)async{await t.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:35));});await t.pump();await t.runAsync(()async{final im=await(key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio:1);final data=await im.toByteData(format:ui.ImageByteFormat.png);File('$out/${t.view.physicalSize.width.toInt()}x${t.view.physicalSize.height.toInt()}-${t.platformDispatcher.textScaleFactor.toStringAsFixed(1)}-k${t.view.viewInsets.bottom.toInt()}-$scene.png').writeAsBytesSync(data!.buffer.asUint8List());im.dispose();});expect(t.takeException(),isNull);}
