import '../../../../39-consolidated-final-mobile-fix/harness/sweep/capture_fonts.dart';
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:get_it/get_it.dart';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/services/profile_preferences.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import '../../../../../../../../test/helpers/passcode_entry_fakes.dart';
import '../../../../21-ai-complete/harness/capture_before_test.dart' as matrix;
import 'package:bonde/features/transactions/data/transaction_record.dart';
import 'package:bonde/features/transactions/data/transaction_filter.dart';
import 'package:bonde/features/transactions/data/transactions_repository.dart';
import 'package:bonde/features/transactions/presentation/transactions_screen.dart';
import 'package:bonde/features/transactions/presentation/transaction_detail_screen.dart';
import 'package:bonde/features/transactions/presentation/transaction_receipt_screen.dart';
import 'package:bonde/features/transactions/presentation/transaction_filter_bottom_sheet.dart';
import '../../../../26-transactions-receipts-complete/harness/after_fixtures.dart';

class Repo extends Mock implements TransactionsRepository {}
TransactionRecord subscription()=>TransactionRecord.fromJson({'id':'sample-subscription','type':'PAYMENT','status':'SUCCESS','approvalStatus':'APPROVED','amount':'11.99','currency':'USD','createdAt':'2026-10-16T13:30:00Z','description':'Music subscription','metadata':{'transactionType':'NEW_SUBSCRIPTION','service':'Example service','plan':'Individual','subscriptionPrice':'11.99','billingFrequency':'Monthly','nextBillingDate':'2026-11-16','card':{'name':'Subscriptions Card','last4':'4821','type':'Merchant-Locked','origin':'Existing card','status':'Active'}}});
TransactionRecord record(String kind)=>kind=='NEW_SUBSCRIPTION'?subscription():designTransaction(kind);
PaginatedResponse<TransactionRecord> page(List<TransactionRecord> rows)=>PaginatedResponse(items:rows,total:rows.length,page:1,pageSize:20,totalPages:1);
const kinds=[...designKinds,'NEW_SUBSCRIPTION'];
const out='docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/26-transactions-receipts-complete/after';
void main(){ setUpAll(loadFallbackFont);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/26-transactions-receipts-complete/after').createSync(recursive:true);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/26-transactions-receipts-complete/before').createSync(recursive:true);WidgetController.hitTestWarningShouldBeFatal=true;
for(final cfg in matrix.configs){group(cfg.name,(){late Repo repo;late EntrySession session;
setUp((){session=EntrySession(unlocked:true);repo=Repo();ProfilePreferences.instance.value={};GetIt.I.registerSingleton<UiFeedbackService>(UiFeedbackService());when(()=>repo.list(page:any(named:'page'))).thenAnswer((_)async=>page([record('ONE_TIME_PURCHASE'),designTransaction('SUBSCRIPTION_RENEWAL',status:'PENDING'),designTransaction('ONLINE_SERVICE_PAYMENT',status:'FAIL'),record('WALLET_FUNDING')]));});
tearDown(()async{await session.close();await GetIt.I.reset();});
Future<GlobalKey> mount(WidgetTester t,Widget child)async{await matrix.setupCapture(t,cfg);final k=GlobalKey();final nav=GlobalKey<NavigatorState>();final routed=child is TransactionDetailScreen||child is TransactionReceiptScreen;await t.pumpWidget(RepaintBoundary(key:k,child:MaterialApp(navigatorKey:nav,debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),scaffoldMessengerKey:AppGlobals.scaffoldMessengerKey,builder:(_,child)=>BlocProvider<SessionCubit>.value(value:session.cubit,child:child!),home:routed?const Scaffold():child)));await t.pumpAndSettle();if(routed){nav.currentState!.push<void>(MaterialPageRoute(builder:(_)=>child));await t.pumpAndSettle();}return k;}
testWidgets('feed search and filter',(t)async{final k=await mount(t,TransactionsScreen(repository:repo));await snap(t,k,'feed');await t.enterText(find.byType(TextField),'Sony');await t.pumpAndSettle();await snap(t,k,'search');await t.enterText(find.byType(TextField),'no-result');await t.pumpAndSettle();await snap(t,k,'search-empty');await t.enterText(find.byType(TextField),'');await t.pumpAndSettle();await t.tap(find.byTooltip('Filter transactions'));await t.pumpAndSettle();await snap(t,k,'filter');await reveal(t,find.text('Apply Filter'));await snap(t,k,'filter-actions');await lower(t);await snap(t,k,'filter-lower');});
for(final mode in ['empty','error']){testWidgets('feed $mode',(t)async{when(()=>repo.list(page:any(named:'page'))).thenAnswer((_)async=>mode=='empty'?page([]):throw const ApiFailure(kind:FailureKind.network,message:'Unable to load transactions. Check your connection and try again.'));final k=await mount(t,TransactionsScreen(repository:repo));await snap(t,k,'feed-$mode');await lower(t);await snap(t,k,'feed-$mode-lower');});}
testWidgets('filter dates',(t)async{final k=await mount(t,Scaffold(body:TransactionFilterBottomSheet(initial:TransactionFilter(startDate:DateTime(2026,10,1),endDate:DateTime(2026,10,16),direction:TransactionDirection.inflow))));await snap(t,k,'filter-dates');});
for(final kind in kinds){
testWidgets('detail $kind',(t)async{final item=record(kind);when(()=>repo.get(item.id)).thenAnswer((_)async=>item);final k=await mount(t,TransactionDetailScreen(transactionId:item.id,repository:repo));await snap(t,k,'detail-${kind.toLowerCase()}');await lower(t);await snap(t,k,'detail-${kind.toLowerCase()}-lower');});
testWidgets('receipt $kind',(t)async{final item=record(kind);when(()=>repo.get(item.id)).thenAnswer((_)async=>item);final k=await mount(t,TransactionReceiptScreen(transactionId:item.id,repository:repo));await snap(t,k,'receipt-${kind.toLowerCase()}');await reveal(t,find.text('Get help'));await snap(t,k,'receipt-${kind.toLowerCase()}-actions');});
}
for(final status in ['PENDING','FAIL']){testWidgets('status $status',(t)async{final item=designTransaction('ONE_TIME_PURCHASE',status:status);when(()=>repo.get(item.id)).thenAnswer((_)async=>item);final k=await mount(t,TransactionReceiptScreen(transactionId:item.id,repository:repo));await snap(t,k,'receipt-${status.toLowerCase()}');await reveal(t,find.text('Get help'));await snap(t,k,'receipt-${status.toLowerCase()}-actions');await t.tap(find.text('Get help'));await t.pumpAndSettle();await snap(t,k,'help-${status.toLowerCase()}');});}
for(final receipt in [false,true]){testWidgets('record error $receipt',(t)async{when(()=>repo.get('sample-error')).thenAnswer((_)async=>throw const ApiFailure(kind:FailureKind.network,message:'Unable to load this transaction. Try again.'));final k=await mount(t,receipt?TransactionReceiptScreen(transactionId:'sample-error',repository:repo):TransactionDetailScreen(transactionId:'sample-error',repository:repo));await snap(t,k,receipt?'receipt-error':'detail-error');});}
});}}
Future<void> lower(WidgetTester t)async{final f=find.byType(Scrollable);if(f.evaluate().isNotEmpty){await t.drag(f.last,const Offset(0,-1800));await t.pumpAndSettle();}}
Future<void> reveal(WidgetTester t,Finder f)async{if(f.evaluate().isEmpty)await t.scrollUntilVisible(f,150,scrollable:find.byType(Scrollable).last);await t.ensureVisible(f);await t.pumpAndSettle();}
Future<void> snap(WidgetTester t,GlobalKey key,String scene)async{await t.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:35));});await t.pump();await t.runAsync(()async{final im=await(key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio:1);final data=await im.toByteData(format:ui.ImageByteFormat.png);File('$out/${t.view.physicalSize.width.toInt()}x${t.view.physicalSize.height.toInt()}-${t.platformDispatcher.textScaleFactor.toStringAsFixed(1)}-k${t.view.viewInsets.bottom.toInt()}-$scene.png').writeAsBytesSync(data!.buffer.asUint8List());im.dispose();});expect(t.takeException(),isNull);}
