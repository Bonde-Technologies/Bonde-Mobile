import 'dart:async';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';
import '../../../../../../test/helpers/passcode_entry_fakes.dart';
import '../../../../../../test/features/finance/secure_card_screen_test.dart' as fake;
import 'before/lib/features/cards/cards_list_cubit.dart';
import 'before/lib/features/cards/presentation/cards_screen.dart';
import 'before/lib/features/cards/data/cards_repository.dart';
import 'before/lib/features/cards/data/card_models.dart';
import 'before/lib/features/finance/secure_card_screen.dart' as old;
import 'cards_samples.dart';
class Repo extends Mock implements CardsRepository {}
class Log extends Mock implements LoggingService {}
void main() {
 testWidgets('baseline disposed list screen can still publish into shared cards', (t) async {
  final repo = Repo(); final log = Log(); final cubit = CardsListCubit(repo,log); addTearDown(cubit.close);
  final gate = Completer<PaginatedResponse<CardDto>>();
  when(()=>repo.list(page:1,pageSize:20,q:'',filter:null)).thenAnswer((_)=>gate.future);
  when(()=>repo.locks(any())).thenAnswer((_)async=>[]);
  await t.pumpWidget(MaterialApp(home:CardsScreen(cubit:cubit))); await t.pump(); await t.pumpWidget(const SizedBox());
  gate.complete(PaginatedResponse<CardDto>(items:[sampleCard()],total:1,page:1,pageSize:20,totalPages:1)); await t.pumpAndSettle();
  expect((cubit.state as CardsListLoaded).items,hasLength(1));
 });
 testWidgets('baseline secure provider view survives same-account reauthentication', (t) async {
  final platform=fake.TestWebViewPlatform(); WebViewPlatform.instance=platform;
  final session=EntrySession(unlocked:true); addTearDown(session.close);
  await t.pumpWidget(BlocProvider<SessionCubit>.value(value:session.cubit,child:MaterialApp(home:Builder(builder:(context)=>Scaffold(body:TextButton(onPressed:()=>Navigator.of(context).push(MaterialPageRoute<void>(builder:(_)=>const old.SecureCardScreen(session:{'token':'fixture','cardId':'fixture'},production:false,baseUrl:'https://api.usebonde.com'))),child:const Text('OPEN')))))));
  await t.tap(find.text('OPEN')); await t.pumpAndSettle();
  session.replace(); await t.pumpAndSettle();
  expect(find.text('Protected provider frame'),findsOneWidget); expect(platform.controller.clearCalls,0);
  await t.pumpWidget(const SizedBox());
 });
}
