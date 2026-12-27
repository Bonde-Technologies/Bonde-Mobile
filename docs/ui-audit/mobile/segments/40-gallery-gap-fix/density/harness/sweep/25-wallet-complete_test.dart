import '../../../../39-consolidated-final-mobile-fix/harness/sweep/capture_fonts.dart';
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:get_it/get_it.dart';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/home/data/home_models.dart';
import '../../../../../../../../test/helpers/passcode_entry_fakes.dart';
import '../../../../../../../../test/helpers/finance_confirmation.dart';
import '../../../../21-ai-complete/harness/capture_before_test.dart' as matrix;
import 'package:bonde/features/wallet/data/wallet_repository.dart';
import 'package:bonde/features/wallet/data/wallet_insights.dart';
import 'package:bonde/features/wallet/data/deposit_quote.dart';
import 'package:bonde/features/wallet/presentation/wallet_screen.dart';
import 'package:bonde/features/wallet/presentation/wallet_flow_screens.dart';
import 'package:bonde/features/wallet/presentation/wallet_budget_screen.dart';
import 'package:bonde/features/wallet/presentation/wallet_analytics_screen.dart';
class Repo extends Mock implements WalletRepository {}
const bank=WalletBank(name:'Example Bank',code:'058');const account=WithdrawalAccount(id:'sample-account',bank:bank,number:'0000000000',name:'EXAMPLE OWNER');
Map<String,dynamic> wallet()=>{'id':'sample-wallet','balance':'11200.00','currency':'NGN'};
WalletBudget budget()=>WalletBudget.fromJson({'currency':'NGN','monthlyBudget':'10520.00','spent':'2232.80','resetAt':'2027-01-01T00:00:00Z','daysRemaining':12,'allocations':[{'id':'sample-card','cardName':'Marketing Budget','last4':'4242','monthlyLimit':'400.00','spent':'280.00','lockTypes':['BUDGET']},{'id':'sample-card-2','cardName':'Travel card','last4':'1234','monthlyLimit':'1200.00','spent':'700.00','lockTypes':['CATEGORY']}]});
List<WalletActivity> activity(){final rows=<WalletActivity>[
 for(final row in [
  ('travel','PAYMENT','SUCCESS','APPROVED','840.20','TRAVEL','2026-12-22T12:00:00Z','Travel purchase'),
  ('shopping','PAYMENT','SUCCESS','APPROVED','1200.00','SHOPPING','2026-12-23T12:00:00Z','Shopping purchase'),
  ('electricity','PAYMENT','SUCCESS','APPROVED','150.50','ELECTRICITY','2026-12-24T12:00:00Z','Electricity'),
  ('uncategorized','PAYMENT','SUCCESS','APPROVED','42.10',null,'2026-12-25T12:00:00Z','Store purchase'),
  ('deposit','DEPOSIT','SUCCESS','APPROVED','500.00',null,'2026-12-26T12:00:00Z','Bank transfer'),
  ('approval','PAYMENT','SUCCESS','PENDING','60.00',null,'2026-12-27T12:00:00Z','Card request'),
  ('incoming','DEPOSIT','PENDING','APPROVED','1247.50',null,'2026-12-27T14:00:00Z','Incoming transfer'),
  ('outgoing','WITHDRAWAL','PENDING','APPROVED','400.00',null,'2026-12-27T15:00:00Z','Pending bank withdrawal'),
 ]) WalletActivity.fromJson({'id':'sample-${row.$1}','type':row.$2,'status':row.$3,'approvalStatus':row.$4,'amount':row.$5,'currency':'NGN','metadata':{'walletCategory':row.$6},'createdAt':row.$7,'description':row.$8})
 ];rows.sort((a,b)=>b.transaction.createdAt.compareTo(a.transaction.createdAt));return rows;}
DepositQuote quote()=>DepositQuote.fromJson({'currency':'NGN','feeBearer':'customer','walletCredit':'50000.00','bondeFee':'1000.00','flutterwaveFee':'1042.42','vat':'78.18','totalToSend':'52120.60'});
const out='docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/25-wallet-complete/after';
void main(){ setUpAll(loadFallbackFont);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/25-wallet-complete/after').createSync(recursive:true);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/25-wallet-complete/before').createSync(recursive:true);WidgetController.hitTestWarningShouldBeFatal=true;setUpAll(()=>registerFallbackValue(account));for(final cfg in matrix.configs){group(cfg.name,(){late Repo repo;late EntrySession session;
setUp((){session=EntrySession(unlocked:true);registerFinanceConfirmation();repo=Repo();GetIt.I.registerSingleton<UiFeedbackService>(UiFeedbackService());when(repo.wallet).thenAnswer((_)async=>wallet());when(repo.bankingOverview).thenAnswer((_)async=>{'customer':{'bankStatus':'READY'}});when(repo.transactions).thenAnswer((_)async=>activity().map((e)=>e.transaction).toList());when(repo.activity).thenAnswer((_)async=>activity());when(repo.budget).thenAnswer((_)async=>budget());when(()=>repo.updateBudget(any())).thenAnswer((_)async=>budget());when(repo.savedAccounts).thenAnswer((_)async=>[account]);when(repo.banks).thenAnswer((_)async=>[bank,const WalletBank(name:'Other Bank',code:'100')]);when(()=>repo.withdrawalFee(amount:any(named:'amount'))).thenAnswer((_)async=>'1.00');when(()=>repo.resolve(bank,any())).thenAnswer((_)async=>account);when(()=>repo.saveAccount(any())).thenAnswer((_)async=>account);

});tearDown(()async{await session.close();await GetIt.I.reset();});
Future<GlobalKey> mount(WidgetTester t,Widget child)async{await matrix.setupCapture(t,cfg);final k=GlobalKey();final navigator=GlobalKey<NavigatorState>();final routed=cfg.name=='390' && child is! WalletScreen && child is! Scaffold;await t.pumpWidget(RepaintBoundary(key:k,child:MaterialApp(navigatorKey:navigator,debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),scaffoldMessengerKey:AppGlobals.scaffoldMessengerKey,builder:(_,child)=>BlocProvider<SessionCubit>.value(value:session.cubit,child:child!),home:routed?const Scaffold():child)));await t.pumpAndSettle();if(routed){navigator.currentState!.push<void>(MaterialPageRoute(builder:(_)=>child));await t.pumpAndSettle();}return k;}
testWidgets('dashboard',(t)async{final k=await mount(t,WalletScreen(repository:repo));await snap(t,k,'dashboard');await t.drag(find.byType(Scrollable).first,const Offset(0,-900));await t.pumpAndSettle();await snap(t,k,'dashboard-lower');});
testWidgets('funding amount',(t)async{final k=await mount(t,FundWalletScreen(repository:repo));await snap(t,k,'funding-amount');await t.drag(find.byType(Scrollable).first,const Offset(0,-1600));await t.pumpAndSettle();await snap(t,k,'funding-keypad');});
testWidgets('funding review and status',(t)async{final k=await mount(t,FundingDetailsScreen(account:{'bankName':bank.name,'accountNumber':account.number,'accountName':account.name},quote:quote()));await snap(t,k,'funding-review');await reveal(t,find.text('I’ve made the transfer'));await t.pumpAndSettle();await snap(t,k,'funding-actions');await t.tap(find.text('I’ve made the transfer'));await t.pumpAndSettle();await snap(t,k,'funding-status');});
testWidgets('saved recipients',(t)async{final k=await mount(t,WithdrawScreen(repository:repo));await snap(t,k,'recipients');});
testWidgets('bank picker and verification',(t)async{final k=await mount(t,AddBankDetailsScreen(repository:repo));await snap(t,k,'bank-empty');await t.tap(find.text('Choose bank'));await t.pumpAndSettle();await snap(t,k,'bank-picker');await reveal(t,find.text(bank.name));await t.pumpAndSettle();await t.tap(find.text(bank.name));await t.pumpAndSettle();await reveal(t,find.byType(TextField));await t.pumpAndSettle();await t.enterText(find.byType(TextField),'0000000000');await t.pumpAndSettle();await snap(t,k,'bank-resolved');});
testWidgets('withdraw amount and review',(t)async{final k=await mount(t,WithdrawAmountScreen(repository:repo,wallet:wallet(),account:account));await snap(t,k,'withdraw-amount');await reveal(t,find.text('₦50.00'));await t.pumpAndSettle();await t.tap(find.text('₦50.00'));await t.pumpAndSettle();await reveal(t,find.text('Continue'));await t.pumpAndSettle();await t.tap(find.text('Continue'));await t.pumpAndSettle();await snap(t,k,'withdraw-review');});
testWidgets('budget and allocations',(t)async{final k=await mount(t,WalletBudgetScreen(repository:repo));await snap(t,k,'budget');await reveal(t,find.text('Marketing Budget'));await t.pumpAndSettle();await t.tap(find.text('Marketing Budget'));await t.pumpAndSettle();await snap(t,k,'allocation');});
testWidgets('budget editor',(t)async{final k=await mount(t,EditWalletBudgetScreen(repository:repo,budget:budget()));await snap(t,k,'budget-editor');});
testWidgets('analytics and categories',(t)async{final k=await mount(t,WalletAnalyticsScreen(repository:repo,currency:'NGN',now:DateTime(2026,12,27)));await snap(t,k,'analytics');await reveal(t,find.text('Categories'));await t.pumpAndSettle();await t.tap(find.text('Categories'));await t.pumpAndSettle();await snap(t,k,'category-chart-lower');await t.drag(find.byType(Scrollable).first,const Offset(0,1800));await t.pumpAndSettle();await snap(t,k,'category-chart');});
testWidgets('standalone categories',(t)async{final k=await mount(t,WalletAnalyticsScreen(repository:repo,currency:'NGN',now:DateTime(2026,12,27),categoriesOnly:true,initialPeriod:AnalyticsPeriod.month));await snap(t,k,'categories-all');});
testWidgets('category chooser',(t)async{final k=await mount(t,Scaffold(body:const WalletCategorySheet()));await snap(t,k,'category-chooser');});
testWidgets('operation receipt',(t)async{final k=await mount(t,const WalletReceiptScreen(result:{'id':'sample-operation','status':'QUEUED','amount':'50.00','currency':'NGN'},account:account));await snap(t,k,'operation-receipt');});

for(final failure in ['wallet','funding','activity','budget']){testWidgets('$failure recovery',(t)async{const error=ApiFailure(kind:FailureKind.network,message:'Unable to load. Check your connection and try again.');if(failure=='wallet'||failure=='funding'){when(repo.wallet).thenAnswer((_)async=>throw error);}else if(failure=='activity'){when(repo.transactions).thenAnswer((_)async=>throw error);}else{when(repo.budget).thenAnswer((_)async=>throw error);}final k=await mount(t,failure=='funding'?FundWalletScreen(repository:repo):failure=='budget'?WalletBudgetScreen(repository:repo):WalletScreen(repository:repo));await snap(t,k,'$failure-error');});}
testWidgets('bank verification error',(t)async{when(()=>repo.resolve(bank,any())).thenAnswer((_)async=>throw const ApiFailure(kind:FailureKind.business,message:'This account number does not match the selected bank.'));final k=await mount(t,AddBankDetailsScreen(repository:repo));await t.tap(find.text('Choose bank'));await t.pumpAndSettle();await reveal(t,find.text(bank.name));await t.tap(find.text(bank.name));await t.pumpAndSettle();await reveal(t,find.byType(TextField));await t.enterText(find.byType(TextField),'0000000000');await t.pumpAndSettle();await snap(t,k,'bank-error');});
testWidgets('budget confirmed update',(t)async{final k=await mount(t,EditWalletBudgetScreen(repository:repo,budget:budget()));await reveal(t,find.text('Continue'));await t.tap(find.text('Continue'));await t.pumpAndSettle();await snap(t,k,'budget-updated');});
testWidgets('analytics periods',(t)async{final k=await mount(t,WalletAnalyticsScreen(repository:repo,currency:'NGN',now:DateTime(2026,12,27)));for(final label in ['Month','Year']){await reveal(t,find.text(label));await t.tap(find.text(label));await t.pumpAndSettle();await snap(t,k,'analytics-${label.toLowerCase()}');}});
testWidgets('category selected',(t)async{final k=await mount(t,Scaffold(body:const WalletCategorySheet()));await reveal(t,find.text('Groceries'));await t.tap(find.text('Groceries'));await t.pumpAndSettle();await snap(t,k,'category-selected');});
for(final status in ['QUEUED','PENDING','SUCCEEDED','FAILED','REVERSED','SUPERSEDED']){testWidgets('withdraw outcome $status',(t)async{when(()=>repo.withdraw(account:any(named:'account'),amount:any(named:'amount'),currency:any(named:'currency'),passcode:any(named:'passcode'),fee:any(named:'fee'),narration:any(named:'narration'))).thenAnswer((_)async=>{'id':'sample-operation','status':status,'amount':'50.00','currency':'NGN'});final k=await mount(t,WithdrawAmountScreen(repository:repo,wallet:wallet(),account:account));await reveal(t,find.text('₦50.00'));await t.tap(find.text('₦50.00'));await t.pumpAndSettle();await reveal(t,find.text('Continue'));await t.tap(find.text('Continue'));await t.pumpAndSettle();await reveal(t,find.text('Confirm withdrawal'));await t.tap(find.text('Confirm withdrawal'));await t.pumpAndSettle();if(status=='QUEUED')await snap(t,k,'withdraw-passcode');await completeWalletConfirmation(t);await t.pumpAndSettle();await snap(t,k,'withdraw-${status.toLowerCase()}');});}
});}}
Future<void> snap(WidgetTester t,GlobalKey key,String scene)async{await t.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:30));});await t.pump();await t.runAsync(()async{final im=await(key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio:1);final data=await im.toByteData(format:ui.ImageByteFormat.png);File('$out/${t.view.physicalSize.width.toInt()}x${t.view.physicalSize.height.toInt()}-${t.platformDispatcher.textScaleFactor.toStringAsFixed(1)}-k${t.view.viewInsets.bottom.toInt()}-$scene.png').writeAsBytesSync(data!.buffer.asUint8List());im.dispose();});expect(t.takeException(),isNull);}

Future<void> reveal(WidgetTester t,Finder target)async{if(target.evaluate().isEmpty)await t.scrollUntilVisible(target,150,scrollable:find.byType(Scrollable).first);await t.ensureVisible(target);await t.pumpAndSettle();}

Future<void> completeWalletConfirmation(WidgetTester t)async{for(final digit in ['1','2','3','4']){final target=find.text(digit).last;await reveal(t,target);await t.tap(target);await t.pump();}await t.pump(const Duration(milliseconds:800));await t.pumpAndSettle();}
