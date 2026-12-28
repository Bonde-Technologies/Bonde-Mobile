import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/finance/finance_setup_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import '../../../entry_audit_test.dart' as fonts;
import '../../../../../../test/helpers/legacy_finance_fakes.dart';
import '../../../../../../test/helpers/passcode_entry_fakes.dart';
import '../../../../../../test/features/finance/legacy_banking_handoff_test.dart' as flow;
import 'finance_setup_screen_before.dart' as old;
const phase=String.fromEnvironment('PHASE',defaultValue:'before');
final output='${Directory.current.path}/docs/ui-audit/mobile/segments/16-legacy-banking-handoff';
Future<void> snap(WidgetTester t,GlobalKey key,String name)async {
 await t.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:100));});await t.pump();
 final boundary=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
 await t.runAsync(()async{final image=await boundary.toImage(pixelRatio:1);final bytes=await image.toByteData(format:ui.ImageByteFormat.png);File('$output/$phase/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());image.dispose();});expect(t.takeException(),isNull);
}
void main(){
 final sizes=[('390x844',const Size(390,844),47.0,34.0,1.0,0.0),('320x568',const Size(320,568),20.0,0.0,1.0,0.0),('360x640-text150',const Size(360,640),24.0,24.0,1.5,0.0),('414x896',const Size(414,896),44.0,34.0,1.0,0.0),('430x932-text200',const Size(430,932),59.0,34.0,2.0,0.0),('568x320-landscape',const Size(568,320),0.0,24.0,1.0,0.0),('600x960-foldable',const Size(600,960),24.0,24.0,1.5,0.0),('320x568-text200',const Size(320,568),20.0,0.0,2.0,0.0),('844x390-notched',const Size(844,390),0.0,21.0,1.0,0.0),('844x390-notched-text200',const Size(844,390),0.0,21.0,2.0,0.0),('390x844-keyboard',const Size(390,844),47.0,34.0,1.0,300.0)];
 for(final size in sizes){for(final scene in ['banking','form-empty','form-filled','interrupted','uncertain','pending','ready','unknown-status']){testWidgets('$phase $scene ${size.$1}',(t)async{
 await fonts.setup(t);await (FontLoader('Inter')..addFont(rootBundle.load('assets/fonts/Inter-Variable.ttf'))).load();await (FontLoader('Roboto')..addFont(Future.value(ByteData.sublistView(File('/home/pappy-coder/snap/flutter/common/flutter/engine/src/flutter/txt/third_party/fonts/Roboto-Regular.ttf').readAsBytesSync())))).load();
 t.view.physicalSize=size.$2;t.view.padding=FakeViewPadding(top:size.$3,bottom:size.$4,left:size.$1.contains('notched')?44:0,right:size.$1.contains('notched')?44:0);
 final fixture=LegacyFinanceFixture();if(scene=='pending')fixture.bankStatus='PROCESSING';if(scene=='ready'){fixture.bankStatus='READY';fixture.sudoStatus='READY';}
 if(scene=='unknown-status')fixture.overviewResult={'userId':'owner','capabilities':{'bankingProvider':'flutterwave','bankingConfigured':true,'configured':true},'customer':<String,dynamic>{}};
 final session=EntrySession(unlocked:true,id:'owner');addTearDown(session.close);final key=GlobalKey();var launches=0;
 final router=GoRouter(initialLocation:'/bank',routes:[GoRoute(path:'/bank',builder:(_,_)=>phase=='before'?old.FinanceSetupScreen(repository:fixture,openConsent:(_)async{launches++;return true;}):FinanceSetupScreen(repository:fixture,openConsent:(_)async{launches++;return true;}))]);addTearDown(router.dispose);
 await t.pumpWidget(BlocProvider<SessionCubit>.value(value:session.cubit,child:RepaintBoundary(key:key,child:MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),routerConfig:router,builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(textScaler:TextScaler.linear(size.$5)),child:child!)))));await t.pumpAndSettle();
 if(['form-empty','form-filled','interrupted','uncertain'].contains(scene)){
  final open=find.text('Complete banking verification');await t.ensureVisible(open);await t.pumpAndSettle();await t.tap(open);await t.pumpAndSettle();
  if(scene!='form-empty')await flow.fillLegacyIdentity(t,changePhone:scene=='interrupted');
  if(scene=='interrupted'||scene=='uncertain'){
    if(scene=='interrupted')fixture.phoneGate=Completer<void>();else fixture.startError=const ApiFailure(kind:FailureKind.timeout,message:'Could not confirm provider response.');
    final submit=find.text('Continue verification');await t.ensureVisible(submit);await t.pumpAndSettle();await t.tap(submit);await t.pumpAndSettle();
    if(scene=='interrupted'){t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);await t.pump();t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);await t.pumpAndSettle();fixture.phoneGate!.complete();await t.pumpAndSettle();}
  }
 }
 t.view.viewInsets=FakeViewPadding(bottom:size.$6);await t.pumpAndSettle();
 final form=['form-empty','form-filled'].contains(scene);
 final scroll=form?phase=='after'?find.byKey(const ValueKey('legacy-identity-scroll')):find.byType(SingleChildScrollView).last:find.byType(ListView).first;
 final scrollable=find.descendant(of:scroll,matching:find.byType(Scrollable));final position=t.state<ScrollableState>(scrollable.first).position;position.jumpTo(0);await t.pump();
 await snap(t,key,'$scene-top-${size.$1}');position.jumpTo(position.maxScrollExtent);await t.pump();
 final action=form?find.text('Continue verification'):find.text('Refresh status');if(action.evaluate().isEmpty){position.jumpTo(0);await t.pump();await t.scrollUntilVisible(action,100,scrollable:scrollable.first,maxScrolls:100);}await t.ensureVisible(action);await t.pumpAndSettle();await snap(t,key,'$scene-action-${size.$1}');
 if(phase=='after'){expect(action.hitTestable(),findsOneWidget);if(form){expect(find.byKey(const ValueKey('legacy-identity-close')).hitTestable(),findsOneWidget);expect(t.getRect(action).bottom,lessThanOrEqualTo(size.$2.height-size.$6-size.$4));}if(scene=='interrupted')expect(fixture.starts,0);if(scene=='uncertain'||scene=='unknown-status')expect(t.widget<FilledButton>(find.widgetWithText(FilledButton,'Complete banking verification')).onPressed,isNull);expect(launches,0);}
 expect(fixture.starts,scene=='uncertain'||scene=='interrupted'&&phase=='before'?1:0);await t.pumpWidget(const SizedBox());await t.pump();
 });}}
}
