import 'dart:async';
import 'package:bonde/core/services/profile_preferences.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import '../../../../../../test/helpers/passcode_entry_fakes.dart';
import '../../../../../../test/helpers/asset_mock.dart';
import '../../../../../../test/helpers/viewport.dart';
import 'before/lib/features/transactions/data/transaction_record.dart';
import 'before/lib/features/transactions/data/transaction_filter.dart';
import 'before/lib/features/transactions/data/transactions_repository.dart';
import 'before/lib/features/transactions/presentation/transaction_detail_screen.dart';
class Repo extends Mock implements TransactionsRepository {}
Map<String,dynamic> json({String id='record',String approval='APPROVED',Map<String,dynamic> metadata=const{}})=>{'id':id,'type':'PAYMENT','status':'SUCCESS','approvalStatus':approval,'amount':'1.00','currency':'USD','createdAt':'2026-10-16T23:30:00Z','description':'Private purchase','metadata':metadata};
void main(){
 tearDown(()=>ProfilePreferences.instance.value={});
 test('baseline filter excludes the day shown in Lagos',(){final r=TransactionRecord.fromJson(json());final deviceDay=r.createdAt.toLocal().day;ProfilePreferences.instance.value={'timeZone':deviceDay==17?'UTC':'Africa/Lagos'};final displayed=DateTime(2026,10,deviceDay==17?16:17);expect(TransactionFilter(startDate:displayed,endDate:displayed).matches(r),isFalse);});
 test('baseline failed filter excludes declined',(){final r=TransactionRecord.fromJson(json(approval:'DECLINED'));expect(const TransactionFilter(status:TransactionFilterStatus.failed).matches(r),isFalse);});
 test('baseline new subscription falls through to payment',(){final r=TransactionRecord.fromJson(json(metadata:{'transactionType':'NEW_SUBSCRIPTION','service':'Example','plan':'Individual','subscriptionPrice':'10.00'}));expect(r.typeLabel,'Payment');expect(r.details.any((d)=>d.label=='Plan'),isFalse);});
 testWidgets('baseline late private read survives account replacement',(t)async{final session=EntrySession(unlocked:true);addTearDown(session.close);final repo=Repo();final pending=Completer<TransactionRecord>();when(()=>repo.get('record')).thenAnswer((_)=>pending.future);setDesignViewport(t);mockImageAssets(t);await t.pumpWidget(BlocProvider<SessionCubit>.value(value:session.cubit,child:MaterialApp(theme:BondeTheme.dark(),home:TransactionDetailScreen(transactionId:'record',repository:repo))));await t.pump(const Duration(milliseconds:1500));session.replace(id:'other');pending.complete(TransactionRecord.fromJson(json()));await t.pumpAndSettle();expect(find.text('Private purchase'),findsWidgets);});
}
