import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'entry_audit_test.dart' as entry;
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



import '/home/pappy-coder/Projects/bonde/Bonde-Mobile/test/features/chats/chat_samples.dart';
import '/home/pappy-coder/Projects/bonde/Bonde-Mobile/test/features/chats/payment_preview_samples.dart';

class Repo extends Mock implements ChatsRepository {}

class Cards extends Mock implements CardsRepository {}

class Passcode extends Mock implements PasscodeRepository {}

class Biometrics extends Mock implements BiometricService {}


Future<void> snap(WidgetTester tester,GlobalKey key,String name)async{
 await tester.pump();
 await tester.runAsync(()async{
 final boundary=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
 final im=await boundary.toImage(pixelRatio:1);final data=await im.toByteData(format:ui.ImageByteFormat.png);
 File('${entry.output}/$name.png').writeAsBytesSync(data!.buffer.asUint8List());im.dispose();
 });
 expect(tester.takeException(),isNull);
}
void main(){
 late Repo repo;
 setUp((){repo=Repo();when(repo.credits).thenAnswer((_)async=>{'total':100,'spendable':100});getIt.registerSingleton<UiFeedbackService>(UiFeedbackService());});
 tearDown(()async=>getIt.reset());
 Future<GlobalKey> mount(WidgetTester tester,{List<ChatMessage>? messages})async{
 await entry.setup(tester);final key=GlobalKey();
 if(messages!=null)when(()=>repo.messages('chat-1')).thenAnswer((_)async=>messages);
 await tester.pumpWidget(RepaintBoundary(key:key,child:MaterialApp(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),scaffoldMessengerKey:AppGlobals.scaffoldMessengerKey,home:ChatScreen(chatId:messages==null?null:'chat-1',repository:repo))));
 await tester.pumpAndSettle();return key;
 }
 testWidgets('AI welcome and typed composer captures',(tester)async{
 final key=await mount(tester);await entry.capture(tester,key,'ai-welcome');
 await tester.enterText(find.byType(TextField),'Find me a flight to London next week');await tester.pumpAndSettle();
 await entry.capture(tester,key,'ai-typing');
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
 await entry.capture(tester,key,'ai-retail-inline');
 await tester.ensureVisible(find.text('Approve purchase'));await tester.pumpAndSettle();
 await entry.capture(tester,key,'ai-retail-actions');
 });
 testWidgets('AI multi-result review sheet capture',(tester)async{
 final key=await mount(tester,messages:[user(),assistant(items:[product(),product(id:'item-2',title:'Alternative headphones')])]);
 await entry.capture(tester,key,'ai-multiple-options');
 await tester.tap(find.text('Sony WH-1000XM5'));await tester.pumpAndSettle();
 await entry.capture(tester,key,'ai-selected-review');
 });
 testWidgets('AI reopened approved item capture',(tester)async{
 final key=await mount(tester,messages:[user(),assistant(items:[product(decision:'APPROVED')])]);
 await entry.capture(tester,key,'ai-reopened-approved');
 expect(find.text('Purchase approval recorded.'),findsOneWidget);
 expect(find.text('Purchase completed'),findsNothing);
 });
 for(final credits in [20,0]){
 testWidgets('AI remaining credits $credits capture',(tester)async{
 when(repo.credits).thenAnswer((_)async=>{'total':credits,'spendable':credits});
 final key=await mount(tester,messages:[user(),assistant(items:[])]);
 await entry.capture(tester,key,'ai-credits-$credits');
 expect(tester.widget<TextField>(find.byType(TextField)).enabled,credits>0);
 });
 }
 for(final mode in ['FLIGHT','SUBSCRIPTION','SOFTWARE']){
 testWidgets('AI item preview $mode capture',(tester)async{
 final key=await mount(tester,messages:[user(),assistant(items:[previewProduct(mode)])]);
 await entry.capture(tester,key,'ai-${mode.toLowerCase()}-inline');
 await tester.ensureVisible(find.text('Approve purchase'));await tester.pumpAndSettle();
 await entry.capture(tester,key,'ai-${mode.toLowerCase()}-actions');
 });
 }
 testWidgets('AI chat history captures',(tester)async{
 await entry.setup(tester);final key=GlobalKey();
 when(()=>repo.history(query:any(named:'query'))).thenAnswer((_)async=>[
 ChatSummary(id:'one',title:'Netflix renewal',updatedAt:DateTime.now().subtract(const Duration(hours:1))),
 ChatSummary(id:'two',title:'Canva Pro purchase',updatedAt:DateTime.now().subtract(const Duration(days:1))),]);
 await tester.pumpWidget(RepaintBoundary(key:key,child:MaterialApp(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),home:ChatHistoryScreen(repository:repo))));
 await entry.capture(tester,key,'ai-history');
 });
}
