import '../../../../39-consolidated-final-mobile-fix/harness/sweep/capture_fonts.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import '../../../../../../../../test/helpers/passcode_entry_fakes.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import '../../../../../entry_audit_test.dart' as entry;
import 'package:flutter/services.dart';
import 'dart:async';

import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_page_skeleton.dart';
import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'package:bonde/features/chats/data/chat_models.dart';
import 'package:bonde/features/chats/data/chats_repository.dart';
import 'package:bonde/features/chats/presentation/chat_history_screen.dart';
import 'package:bonde/features/chats/presentation/chat_screen.dart';
import 'package:bonde/features/chats/presentation/widgets/chat_product_card.dart';
import 'package:bonde/features/passcode/data/passcode_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';



import '../../../../../../../../test/features/chats/chat_samples.dart';
import '../../../../../../../../test/features/chats/payment_preview_samples.dart';

class Repo extends Mock implements ChatsRepository {}

class Cards extends Mock implements CardsRepository {}

class Passcode extends Mock implements PasscodeRepository {}

class Biometrics extends Mock implements BiometricService {}


Future<void> snap(WidgetTester tester,GlobalKey key,String name)async{
 await tester.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:40));});await tester.pump();
 await tester.runAsync(()async{
 final boundary=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
 final im=await boundary.toImage(pixelRatio:1);final data=await im.toByteData(format:ui.ImageByteFormat.png);
 File('$out/${tester.view.physicalSize.width.toInt()}x${tester.view.physicalSize.height.toInt()}-${tester.platformDispatcher.textScaleFactor.toStringAsFixed(1)}-k${tester.view.viewInsets.bottom.toInt()}-${name}.png').writeAsBytesSync(data!.buffer.asUint8List());im.dispose();
 });
 expect(tester.takeException(),isNull);
}
void register(CaptureConfig cfg){

 late Repo repo; late EntrySession aiSession;
 setUp(() { aiSession = EntrySession(unlocked:true); });
 tearDown(() async { await aiSession.close(); });
 setUp((){repo=Repo();when(repo.credits).thenAnswer((_)async=>{'total':100,'spendable':100,'accountPlan':'FREE','welcomeAllowance':10,'welcome':10,'purchased':90});getIt.registerSingleton<UiFeedbackService>(UiFeedbackService());});
 tearDown(()async=>getIt.reset());
 Future<GlobalKey> mount(WidgetTester tester,{List<ChatMessage>? messages})async{
 await setupCapture(tester,cfg);final key=GlobalKey();
 if(messages!=null)when(()=>repo.messages('chat-1')).thenAnswer((_)async=>messages);
 await tester.pumpWidget(RepaintBoundary(key:key,child:MaterialApp(builder: (_,child)=>BlocProvider<SessionCubit>.value(value:aiSession.cubit,child:child!),debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),scaffoldMessengerKey:AppGlobals.scaffoldMessengerKey,home:ChatScreen(chatId:messages==null?null:'chat-1',repository:repo))));
 await tester.pumpAndSettle();return key;
 }
 testWidgets('AI welcome and typed composer captures',(tester)async{
 final key=await mount(tester);await snap(tester,key,'ai-welcome');
 await tester.enterText(find.byType(TextField),'Find me a flight to London next week');await tester.pumpAndSettle();
 await snap(tester,key,'ai-typing');
 });
 testWidgets('AI pending response capture',(tester)async{
 final pending=Completer<ChatMessage>();
 when(()=>repo.send('chat-1','Find headphones')).thenAnswer((_)async=>user());
 when(()=>repo.respond('chat-1','user-1')).thenAnswer((_)=>pending.future);
 final key=await mount(tester,messages:[user(),assistant(items:[])]);
 await tester.enterText(find.byType(TextField),'Find headphones');await tester.testTextInput.receiveAction(TextInputAction.done);
 await tester.pump();await tester.pump(const Duration(milliseconds:400));
 await snap(tester,key,'ai-thinking');
 pending.complete(assistant(items:[]));await tester.pumpAndSettle();
 });
 testWidgets('AI single preview and approved item captures',(tester)async{
 final key=await mount(tester,messages:[user(),assistant(items:[previewProduct('RETAIL')])]);
 await snap(tester,key,'ai-retail-inline');
 await tester.ensureVisible(find.text('Review purchase →').first);await tester.pumpAndSettle();await tester.tap(find.text('Review purchase →').first);await tester.pumpAndSettle();expect(find.text('Review purchase'),findsOneWidget);
 await tester.ensureVisible(find.text('Approve purchase'));await tester.pumpAndSettle();
 await snap(tester,key,'ai-retail-actions');
 });
 testWidgets('AI multi-result review sheet capture',(tester)async{
 final key=await mount(tester,messages:[user(),assistant(items:[product(),product(id:'item-2',title:'Alternative headphones')])]);
 await snap(tester,key,'ai-multiple-options');
 await tester.ensureVisible(find.text('Review purchase →').first);await tester.pumpAndSettle();await tester.tap(find.text('Review purchase →').first);await tester.pumpAndSettle();expect(find.text('Review purchase'),findsOneWidget);
 await snap(tester,key,'ai-selected-review');
 });
 testWidgets('AI reopened approved item capture',(tester)async{
 final key=await mount(tester,messages:[user(),assistant(items:[product(decision:'APPROVED')])]);
 await snap(tester,key,'ai-reopened-approved');
 expect(find.text('Purchase approval recorded.'),findsOneWidget);
 expect(find.text('Purchase completed'),findsNothing);
 });
 for(final credits in [20,0]){
 testWidgets('AI remaining credits $credits capture',(tester)async{
 when(repo.credits).thenAnswer((_)async=>{'total':credits,'spendable':credits,'accountPlan':'FREE','welcomeAllowance':10,'welcome':credits==0?0:10,'purchased':credits==0?0:10});
 final key=await mount(tester,messages:[user(),assistant(items:[])]);
 await snap(tester,key,'ai-credits-$credits');
 await tester.tap(find.byIcon(Icons.keyboard_arrow_down));await tester.pumpAndSettle();
 await snap(tester,key,'ai-credit-panel-$credits');
 Navigator.of(tester.element(find.text('Welcome AI credits'))).pop();await tester.pumpAndSettle();
 expect(tester.widget<TextField>(find.byType(TextField)).enabled,credits>0);
 });
 }
 for(final mode in ['FLIGHT','SUBSCRIPTION','SOFTWARE']){
 testWidgets('AI item preview $mode capture',(tester)async{
 final key=await mount(tester,messages:[user(),assistant(items:[previewProduct(mode)])]);
 await snap(tester,key,'ai-${mode.toLowerCase()}-inline');
 await tester.ensureVisible(find.text('Review purchase →').first);await tester.pumpAndSettle();await tester.tap(find.text('Review purchase →').first);await tester.pumpAndSettle();expect(find.text('Review purchase'),findsOneWidget);
 await tester.ensureVisible(find.text('Approve purchase'));await tester.pumpAndSettle();
 await snap(tester,key,'ai-${mode.toLowerCase()}-actions');
 });
 }
 testWidgets('AI credits unavailable capture',(tester)async{
 when(repo.credits).thenThrow(StateError('controlled billing outage'));
 final key=await mount(tester);await snap(tester,key,'ai-credits-unavailable');
 });
 testWidgets('AI Premium usage capture',(tester)async{
 when(repo.credits).thenAnswer((_)async=>{'accountPlan':'PREMIUM','granted':1000,'used':120,'plan':880,'welcome':5,'purchased':200,'spendable':1085});
 final key=await mount(tester);await snap(tester,key,'ai-premium-strip');
 await tester.tap(find.byIcon(Icons.keyboard_arrow_down));await tester.pumpAndSettle();await snap(tester,key,'ai-premium-panel');
 });
 testWidgets('AI chat history captures',(tester)async{
 await setupCapture(tester,cfg);final key=GlobalKey();
 when(()=>repo.history(query:any(named:'query'))).thenAnswer((_)async=>[
 ChatSummary(id:'one',title:'Netflix renewal',updatedAt:DateTime.now().subtract(const Duration(hours:1))),
 ChatSummary(id:'two',title:'Canva Pro purchase',updatedAt:DateTime.now().subtract(const Duration(days:1))),]);
 await tester.pumpWidget(RepaintBoundary(key:key,child:MaterialApp(builder: (_,child)=>BlocProvider<SessionCubit>.value(value:aiSession.cubit,child:child!),debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),home:ChatHistoryScreen(repository:repo))));
 await snap(tester,key,'ai-history');
 });
}

const out='docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/21-ai-complete/after';
class CaptureConfig { const CaptureConfig(this.name,this.size,{this.scale=1,this.top=24,this.bottom=24,this.side=0,this.keyboard=0});final String name;final Size size;final double scale,top,bottom,side,keyboard; }
const configs=[CaptureConfig('390',Size(390,844),top:47,bottom:34),CaptureConfig('320',Size(320,568),top:20,bottom:0),CaptureConfig('360150',Size(360,640),scale:1.5),CaptureConfig('414',Size(414,896),top:44,bottom:34),CaptureConfig('430200',Size(430,932),scale:2,top:59,bottom:34),CaptureConfig('landscape',Size(568,320),top:0),CaptureConfig('foldable',Size(600,960),scale:1.5),CaptureConfig('320200',Size(320,568),scale:2,top:20,bottom:0),CaptureConfig('notched',Size(844,390),top:0,bottom:21,side:44),CaptureConfig('notched200',Size(844,390),scale:2,top:0,bottom:21,side:44),CaptureConfig('keyboard',Size(390,844),top:47,bottom:34,keyboard:300)];
Future<void> setupCapture(WidgetTester t,CaptureConfig cfg)async{await entry.setup(t);await(FontLoader('Inter')..addFont(rootBundle.load('assets/fonts/Inter-Variable.ttf'))).load();t.view.physicalSize=cfg.size;t.view.padding=FakeViewPadding(top:cfg.top,bottom:cfg.bottom,left:cfg.side,right:cfg.side);t.view.viewInsets=FakeViewPadding(bottom:cfg.keyboard);t.platformDispatcher.textScaleFactorTestValue=cfg.scale;addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);}
void main(){ setUpAll(loadFallbackFont);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/21-ai-complete/after').createSync(recursive:true);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/21-ai-complete/before').createSync(recursive:true);WidgetController.hitTestWarningShouldBeFatal = true;for(final cfg in configs){group(cfg.name,()=>register(cfg));}}
