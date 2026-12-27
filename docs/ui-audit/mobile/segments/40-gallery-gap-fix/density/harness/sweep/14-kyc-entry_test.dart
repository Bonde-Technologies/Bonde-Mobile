import '../../../../39-consolidated-final-mobile-fix/harness/sweep/capture_fonts.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/finance/finance_repository.dart';
import 'package:bonde/features/finance/kyc_entry_screen.dart';
import 'package:bonde/features/profile/presentation/settings_screens.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import '../../../../../entry_audit_test.dart' as fonts;
import '../../../../../../../../test/helpers/kyc_entry_fakes.dart';
import '../../../../../../../../test/helpers/passcode_entry_fakes.dart';
import '../../../../../../../../test/features/finance/kyc_entry_screen_test.dart' as flow;
import '../../../../14-kyc-entry/harness/finance_setup_screen_before.dart' as old;
import '../../../../14-kyc-entry/harness/settings_screen_before.dart' as old_settings;

const phase=String.fromEnvironment('PHASE',defaultValue:'before');
final output='${Directory.current.path}/docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/14-kyc-entry';
class LegacyRepo extends FinanceRepository {
  LegacyRepo(this.fixture):super(KycApiMock());
  final KycFixture fixture;
  @override Future<Map<String,dynamic>> overview()=>fixture.overview(CancelToken());
  @override Future<Map<String,dynamic>> profile()=>fixture.profile(CancelToken());
  @override Future<Map<String,dynamic>> bankConsent()=>fixture.consent(CancelToken());
  @override Future<Map<String,dynamic>?> pending()async=>null;
  @override Future<List<Map<String,dynamic>>> list(String resource)async=>[];
  @override Future<Map<String,dynamic>> post(String resource,Map<String,dynamic> body)async {
    if(resource=='identity/reconcile'){await fixture.reconcile(CancelToken());return {};}
    return fixture.start(body,CancelToken());
  }
}
Future<void> snap(WidgetTester t,GlobalKey key,String name)async {
 await t.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:100));});await t.pump();
 final boundary=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
 await t.runAsync(()async{final image=await boundary.toImage(pixelRatio:1);final bytes=await image.toByteData(format:ui.ImageByteFormat.png);File('$output/$phase/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());image.dispose();});expect(t.takeException(),isNull);
}
void main(){ setUpAll(loadFallbackFont);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/14-kyc-entry/after').createSync(recursive:true);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/14-kyc-entry/before').createSync(recursive:true);
 final sizes=[('390x844',const Size(390,844),47.0,34.0,1.0,0.0),('320x568',const Size(320,568),20.0,0.0,1.0,0.0),('360x640-text150',const Size(360,640),24.0,24.0,1.5,0.0),('414x896',const Size(414,896),44.0,34.0,1.0,0.0),('430x932-text200',const Size(430,932),59.0,34.0,2.0,0.0),('568x320-landscape',const Size(568,320),0.0,24.0,1.0,0.0),('600x960-foldable',const Size(600,960),24.0,24.0,1.5,0.0),('320x568-text200',const Size(320,568),20.0,0.0,2.0,0.0),('844x390-notched',const Size(844,390),0.0,21.0,1.0,0.0),('844x390-notched-text200',const Size(844,390),0.0,21.0,2.0,0.0),('390x844-keyboard',const Size(390,844),47.0,34.0,1.0,300.0)];
 for(final size in sizes){for(final scene in ['entry','identifiers','filled','invalid','details','pending','unavailable','error','settings']){testWidgets('$phase $scene ${size.$1}',(t)async{
 await fonts.setup(t);await (FontLoader('Inter')..addFont(rootBundle.load('assets/fonts/Inter-Variable.ttf'))).load();await (FontLoader('Roboto')..addFont(Future.value(ByteData.sublistView(File('/home/pappy-coder/snap/flutter/common/flutter/engine/src/flutter/txt/third_party/fonts/Roboto-Regular.ttf').readAsBytesSync())))).load();
 t.view.physicalSize=size.$2;t.view.padding=FakeViewPadding(top:size.$3,bottom:size.$4,left:size.$1.contains('notched')?44:0,right:size.$1.contains('notched')?44:0);
 final fixture=KycFixture();if(scene=='pending')fixture.status='PROCESSING';if(scene=='unavailable')fixture.configured=false;if(scene=='error')fixture.failLoad=true;
 final session=EntrySession(unlocked:true);addTearDown(session.close);final key=GlobalKey();final api=KycApiMock();when(()=>api.get<dynamic>(any())).thenAnswer((_)async=>Response<dynamic>(requestOptions:RequestOptions(path:'fixture'),data:<String,dynamic>{}));getIt.registerSingleton<ApiClient>(api);addTearDown(getIt.reset);
 final router=GoRouter(initialLocation:'/kyc',routes:[GoRoute(path:'/kyc',builder:(_,_)=>scene=='settings'?(phase=='before'?const old_settings.SettingsScreen():const SettingsScreen()):phase=='before'?old.FinanceSetupScreen(repository:LegacyRepo(fixture),openConsent:(_)async=>true):KycEntryScreen(repository:fixture,openConsent:(_)async=>true))]);addTearDown(router.dispose);
 await t.pumpWidget(BlocProvider<SessionCubit>.value(value:session.cubit,child:RepaintBoundary(key:key,child:MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),routerConfig:router,builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(textScaler:TextScaler.linear(size.$5)),child:child!)))));await t.pumpAndSettle();
 final formScene=['identifiers','filled','invalid','details'].contains(scene);
 if(phase=='before'&&formScene){final open=find.text('Complete banking verification');await t.ensureVisible(open);await t.pumpAndSettle();await t.tap(open);await t.pumpAndSettle();}
 if(['filled','invalid'].contains(scene)){
  final field=find.byKey(ValueKey(phase=='before'?'identity-identityNumber':'kyc-bvn'));await t.ensureVisible(field);await t.enterText(field,scene=='invalid'?'00000000':'00000000001');t.testTextInput.hide();await t.pumpAndSettle();
  if(phase=='after'&&scene=='filled'){await t.tap(find.byKey(const ValueKey('kyc-bvn-reveal')));await t.pump();}
  if(phase=='after'&&scene=='invalid'){await t.tap(find.byKey(const ValueKey('kyc-continue')));await t.pumpAndSettle();}
 }
 if(scene=='details'){
  if(phase=='after'){await flow.enterKycBvn(t);await flow.fillKycDetails(t);expect(t.widget<Checkbox>(find.byType(Checkbox)).value,isTrue);}
  else{for(final f in {'firstName':'Fixture','lastName':'Tester','dob':'1990-01-01','identityNumber':'00000000001','line1':'Fixture Street','city':'Lagos','state':'Lagos','postalCode':'100001'}.entries){t.widget<TextFormField>(find.byKey(ValueKey('identity-${f.key}'))).controller!.text=f.value;}final box=find.byType(Checkbox);await t.ensureVisible(box);await t.pumpAndSettle();await t.tap(box);await t.pump();}
 }
 // Inject keyboard insets after entry actions; no native keyboard is imitated.
 t.view.viewInsets=FakeViewPadding(bottom:size.$6);await t.pumpAndSettle();
 final scroll=phase=='before'&&formScene?find.byType(SingleChildScrollView).last:phase=='after'&&scene!='settings'?find.byKey(const ValueKey('kyc-scroll')):find.byType(Scrollable).first;
 final scrollable=scene=='settings'?find.byType(Scrollable):find.descendant(of:scroll,matching:find.byType(Scrollable));
 if(scrollable.evaluate().isNotEmpty){t.state<ScrollableState>(scrollable.first).position.jumpTo(0);await t.pump();}
 await snap(t,key,'$scene-top-${size.$1}');
 if(phase=='after'&&formScene&&scrollable.evaluate().isNotEmpty){final position=t.state<ScrollableState>(scrollable.first).position;position.jumpTo(position.maxScrollExtent);await t.pump();}
 Finder action;
 if(scene=='settings'){action=phase=='after'?find.byKey(const ValueKey('settings-identity-verification')):find.text('Security');}
 else if(phase=='before'){action=formScene?find.text('Continue verification'):scene=='error'?find.text('Retry'):find.text('Refresh status');}
 else{action=scene=='pending'?find.byKey(const ValueKey('kyc-open-consent')):scene=='unavailable'?find.text('Refresh status'):scene=='error'?find.text('Try again'):find.byKey(const ValueKey('kyc-continue'));}
 if(action.evaluate().isNotEmpty){await t.ensureVisible(action);await t.pumpAndSettle();if(phase=='after')expect(action.hitTestable(),findsOneWidget);}
 await snap(t,key,'$scene-action-${size.$1}');
 if(phase=='after'&&['entry','identifiers','filled','invalid','details'].contains(scene)){expect(find.byKey(const ValueKey('kyc-back')).hitTestable(),findsOneWidget);expect(t.getRect(action).bottom,lessThanOrEqualTo(size.$2.height-size.$6-size.$4));}
 expect(fixture.starts,0);await t.pumpWidget(const SizedBox());await t.pump();
 });}}
}
