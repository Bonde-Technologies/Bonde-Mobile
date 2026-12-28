import 'dart:async';
import 'entry_audit_test.dart' as entry;
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/profile_preferences.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/transactions/data/transaction_record.dart';
import 'package:bonde/features/transactions/data/transaction_filter.dart';
import 'package:bonde/features/transactions/data/transactions_repository.dart';
import 'package:bonde/features/transactions/presentation/transaction_filter_bottom_sheet.dart';
import 'package:bonde/features/transactions/presentation/transaction_detail_screen.dart';
import 'package:bonde/features/transactions/presentation/transaction_receipt_screen.dart';
import 'package:bonde/features/transactions/presentation/transactions_screen.dart';
import 'package:bonde/core/utils/date_helpers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import '/home/pappy-coder/Projects/bonde/Bonde-Mobile/test/features/transactions/transaction_design_samples.dart';
class Repo extends Mock implements TransactionsRepository {}
PaginatedResponse<TransactionRecord> page(List<TransactionRecord> items)=>PaginatedResponse(items:items,total:items.length,page:1,pageSize:20,totalPages:1);
TransactionRecord newSubscription()=>TransactionRecord.fromJson({'id':'audit-new-subscription','type':'PAYMENT','status':'SUCCESS','approvalStatus':'APPROVED','amount':'11.99','currency':'USD','createdAt':'2026-10-16T13:30:00Z','description':'Spotify Premium','frequency':'MONTHLY','metadata':{'transactionType':'NEW_SUBSCRIPTION','service':'Spotify','plan':'Premium Individual','billingFrequency':'Monthly','subscriptionPrice':'11.99','nextBillingDate':'November 16, 2026','card':{'name':'Subscriptions Card','last4':'4821','type':'Merchant-Locked','origin':'Existing card','status':'Active'}}});
void main(){late Repo repo;
setUp((){repo=Repo();GetIt.instance.registerSingleton<UiFeedbackService>(UiFeedbackService());addTearDown(GetIt.instance.reset);});
Future<GlobalKey> mount(WidgetTester tester,Widget screen)async{await entry.setup(tester);final key=GlobalKey();await tester.pumpWidget(RepaintBoundary(key:key,child:MaterialApp(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),scaffoldMessengerKey:AppGlobals.scaffoldMessengerKey,home:screen)));await tester.pumpAndSettle();return key;}
testWidgets('Feed mixed statuses, search and filter captures',(tester)async{
final items=[designTransaction('ONE_TIME_PURCHASE'),designTransaction('SUBSCRIPTION_RENEWAL',status:'PENDING'),designTransaction('ONLINE_SERVICE_PAYMENT',status:'FAIL'),designTransaction('WALLET_FUNDING')];
when(()=>repo.list()).thenAnswer((_)async=>page(items));final key=await mount(tester,TransactionsScreen(repository:repo));await entry.capture(tester,key,'transactions-feed');
await tester.enterText(find.byType(TextField),'Sony');await tester.pumpAndSettle();expect(find.text('Sony WH-1000XM5'),findsOneWidget);expect(find.text('Wallet funding'),findsNothing);await entry.capture(tester,key,'transactions-search');
await tester.enterText(find.byType(TextField),'no-result');await tester.pumpAndSettle();await entry.capture(tester,key,'transactions-no-results');
await tester.enterText(find.byType(TextField),'');await tester.pumpAndSettle();await tester.tap(find.byTooltip('Filter transactions'));await tester.pumpAndSettle();await entry.capture(tester,key,'transactions-filter-default');
await tester.tap(find.text('Inflow'));await tester.tap(find.text('Completed'));await tester.tap(find.text('Apply Filter'));await tester.pumpAndSettle();expect(find.text('Wallet funding'),findsOneWidget);expect(find.text('Sony WH-1000XM5'),findsNothing);await entry.capture(tester,key,'transactions-filtered');
await tester.tap(find.byTooltip('Filter transactions'));await tester.pumpAndSettle();await tester.tap(find.text('Reset'));await tester.tap(find.text('Apply Filter'));await tester.pumpAndSettle();expect(find.text('Sony WH-1000XM5'),findsOneWidget);
});
testWidgets('Filter with reference dates capture',(tester)async{final key=await mount(tester,Scaffold(body:TransactionFilterBottomSheet(initial:TransactionFilter(startDate:DateTime(2024,9,1),endDate:DateTime(2024,9,15),direction:TransactionDirection.inflow))));await entry.capture(tester,key,'transactions-filter-dates');});
for(final kind in [...designKinds,'NEW_SUBSCRIPTION']){
testWidgets('Capture detail $kind',(tester)async{final record=kind=='NEW_SUBSCRIPTION'?newSubscription():designTransaction(kind);when(()=>repo.get(record.id)).thenAnswer((_)async=>record);final key=await mount(tester,TransactionDetailScreen(transactionId:record.id,repository:repo));await entry.capture(tester,key,'transactions-detail-${kind.toLowerCase()}');await tester.ensureVisible(find.text('View Receipt'));await tester.pumpAndSettle();await entry.capture(tester,key,'transactions-detail-${kind.toLowerCase()}-lower');if(kind=='NEW_SUBSCRIPTION'){expect(record.typeLabel,'Payment');expect(record.details.any((r)=>r.label=='Plan'),false);expect(record.details.any((r)=>r.label=='Next billing date'),false);}});
}
for(final status in ['SUCCESS','PENDING','FAIL']){
testWidgets('Receipt capture $status',(tester)async{final record=designTransaction('ONE_TIME_PURCHASE',status:status);when(()=>repo.get(record.id)).thenAnswer((_)async=>record);final key=await mount(tester,TransactionReceiptScreen(transactionId:record.id,repository:repo));await entry.capture(tester,key,'transactions-receipt-${status.toLowerCase()}');await tester.ensureVisible(find.text('Get help'));await tester.pumpAndSettle();await entry.capture(tester,key,'transactions-receipt-${status.toLowerCase()}-lower');if(status=='SUCCESS'){await tester.tap(find.text('Get help'));await tester.pumpAndSettle();await entry.capture(tester,key,'transactions-receipt-help');expect(find.text('Transaction help'),findsOneWidget);}});
}
testWidgets('Empty Make a transfer routes to fund wallet',(tester)async{await entry.setup(tester);when(()=>repo.list()).thenAnswer((_)async=>page([]));final router=GoRouter(initialLocation:AppRoutes.transactions,routes:[GoRoute(path:AppRoutes.transactions,builder:(_,_)=>TransactionsScreen(repository:repo)),GoRoute(path:AppRoutes.fundWallet,builder:(_,_)=>const Scaffold(body:Text('Mock fund-wallet destination')))]);addTearDown(router.dispose);final key=GlobalKey();await tester.pumpWidget(RepaintBoundary(key:key,child:MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),routerConfig:router)));await tester.pumpAndSettle();await entry.capture(tester,key,'transactions-empty');await tester.tap(find.text('Make a transfer'));await tester.pumpAndSettle();expect(find.text('Mock fund-wallet destination'),findsOneWidget);});
test('Profile timezone and calendar filter use different date boundaries',(){final timestamp=DateTime.parse('2026-10-16T23:30:00Z'); final deviceDay=timestamp.toLocal().day; ProfilePreferences.instance.value={'timeZone':deviceDay==17?'UTC':'Africa/Lagos'};addTearDown(()=>ProfilePreferences.instance.value={});final r=TransactionRecord.fromJson({'id':'timezone-audit','type':'PAYMENT','status':'SUCCESS','approvalStatus':'APPROVED','amount':'1.00','currency':'USD','createdAt':timestamp.toIso8601String()});final shownDay=DateHelpers.display(r.createdAt);expect(shownDay.day,isNot(deviceDay));expect(TransactionFilter(startDate:shownDay,endDate:shownDay).matches(r),false);});
}
