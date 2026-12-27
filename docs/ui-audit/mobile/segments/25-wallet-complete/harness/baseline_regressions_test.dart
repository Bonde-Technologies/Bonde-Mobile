import 'dart:async';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/finance/finance_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import '../../../../../../test/helpers/asset_mock.dart';
import '../../../../../../test/helpers/passcode_entry_fakes.dart';
import '../../../../../../test/helpers/viewport.dart';
import 'before/lib/features/wallet/data/wallet_repository.dart';
import 'before/lib/features/wallet/presentation/wallet_flow_screens.dart';
import 'before/lib/features/wallet/presentation/wallet_screen.dart';
import 'before/lib/features/wallet/presentation/widgets/wallet_transaction_tile.dart';
import 'capture_before_test.dart' as f;

void main(){
 late f.Repo repo;late EntrySession session;
 setUp((){repo=f.Repo();session=EntrySession(unlocked:true);GetIt.I.registerSingleton<UiFeedbackService>(UiFeedbackService());when(repo.wallet).thenAnswer((_)async=>f.wallet());when(repo.transactions).thenAnswer((_)async=>[]);when(repo.budget).thenAnswer((_)async=>f.budget());when(repo.bankingOverview).thenAnswer((_)async=>{'customer':{'bankStatus':'READY'}});});
 tearDown(()async{await session.close();await GetIt.I.reset();});
 Future<void> mount(WidgetTester t,Widget child)async{setDesignViewport(t);mockImageAssets(t);await t.pumpWidget(BlocProvider<SessionCubit>.value(value:session.cubit,child:MaterialApp(theme:BondeTheme.dark(),scaffoldMessengerKey:AppGlobals.scaffoldMessengerKey,home:child)));await t.pumpAndSettle();}
 testWidgets('baseline duplicate Continue starts two fee lookups',(t)async{final gates=<Completer<String>>[];when(()=>repo.withdrawalFee(amount:any(named:'amount'))).thenAnswer((_){final c=Completer<String>();gates.add(c);return c.future;});await mount(t,WithdrawAmountScreen(repository:repo,wallet:f.wallet(),account:f.account));await f.reveal(t,find.text('₦50.00'));await t.tap(find.text('₦50.00'));await t.pumpAndSettle();await f.reveal(t,find.text('Continue'));await t.tap(find.text('Continue'));await t.pump();await t.tap(find.text('Continue'));await t.pump();expect(gates.length,2);await t.pumpWidget(const SizedBox());for(final c in gates){c.complete('1.00');}await t.pump();});
 testWidgets('baseline pending approval is labelled Successful',(t)async{final row=f.activity().firstWhere((a)=>a.transaction.id=='sample-approval');await mount(t,Scaffold(body:walletTransactionTile(row.transaction)));expect(find.text('Successful'),findsOneWidget);expect(find.text('Pending'),findsNothing);});
 testWidgets('baseline activity failure becomes empty successful history',(t)async{when(repo.transactions).thenAnswer((_)async=>throw const ApiFailure(kind:FailureKind.network,message:'History failed'));await mount(t,WalletScreen(repository:repo));await t.scrollUntilVisible(find.text('No transactions yet'),150,scrollable:find.byType(Scrollable).first);expect(find.text('No transactions yet'),findsOneWidget);});
 test('baseline withdrawal ignores inactive finance scope before quote',()async{final api=EntryApi()..error=StateError('stop at quote');final repository=WalletRepository(api);final scope=FinanceRequestScope(cancel:CancelToken(),isActive:()=>false,owner:'old');await expectLater(withFinanceHandoff(scope,()=>repository.withdraw(account:f.account,amount:'50.00',currency:'NGN',passcode:'1234',fee:'1.00')),throwsStateError);expect(api.paths,['/finance/quote']);});
}
