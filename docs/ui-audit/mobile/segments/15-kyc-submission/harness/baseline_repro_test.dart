import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import '../../../../../../test/helpers/kyc_entry_fakes.dart';
import '../../../../../../test/helpers/passcode_entry_fakes.dart';
import 'kyc_entry_screen_before.dart' as old;
void main(){
 testWidgets('archived non-null incomplete customer is inferred as fresh PENDING setup',(t)async{
  final fixture=KycFixture()..overviewResult={'userId':'entry-test','capabilities':{'bankingProvider':'flutterwave','bankingConfigured':true},'customer':<String,dynamic>{}};
  final session=EntrySession(unlocked:true);addTearDown(session.close);
  final router=GoRouter(initialLocation:'/kyc',routes:[GoRoute(path:'/kyc',builder:(_,_)=>old.KycEntryScreen(repository:fixture))]);addTearDown(router.dispose);
  await t.pumpWidget(BlocProvider<SessionCubit>.value(value:session.cubit,child:MaterialApp.router(theme:BondeTheme.dark(),routerConfig:router)));await t.pumpAndSettle();
  expect(find.byKey(const ValueKey('kyc-bvn')),findsOneWidget);expect(find.byKey(const ValueKey('kyc-continue')),findsOneWidget);
 });
}
