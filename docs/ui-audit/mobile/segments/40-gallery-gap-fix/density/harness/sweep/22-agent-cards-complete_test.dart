import '../../../../39-consolidated-final-mobile-fix/harness/sweep/capture_fonts.dart';
import 'package:bonde/features/cards/presentation/merchant_setup_screen.dart';
import 'package:bonde/features/cards/presentation/widgets/agent_card_widget.dart';
import 'package:bonde/features/cards/presentation/widgets/choose_merchant_sheet.dart';
import 'package:bonde/features/cards/presentation/widgets/choose_category_sheet.dart';
import '../../../../../entry_audit_test.dart' as entry;
import '../../../../21-ai-complete/harness/capture_before_test.dart' as matrix;
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import '../../../../../../../../test/helpers/passcode_entry_fakes.dart';
import 'package:bonde/features/cards/cards_list_cubit.dart';
import 'package:bonde/features/cards/create_card_cubit.dart';
import 'package:bonde/features/cards/presentation/cards_screen.dart';
import 'package:bonde/features/cards/presentation/create_card_screen.dart';
import 'package:bonde/features/cards/presentation/widgets/card_capacity_sheet.dart';
import 'package:bonde/core/widgets/bonde_bottom_nav_bar.dart';
import 'dart:async';

import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_virtual_card.dart';
import 'package:bonde/core/widgets/skeleton.dart';
import 'package:bonde/features/cards/cards_detail_cubit.dart';
import 'package:bonde/features/cards/data/card_access.dart';
import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'package:bonde/features/cards/presentation/card_activity_screen.dart';
import 'package:bonde/features/cards/presentation/card_details_screen.dart';
import 'package:bonde/features/cards/presentation/edit_card_rules_screen.dart';
import 'package:bonde/features/cards/presentation/widgets/card_action_confirmation_sheet.dart';
import 'package:bonde/features/cards/presentation/widgets/card_variant_details.dart';
import 'package:bonde/features/cards/presentation/widgets/limit_amount_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';


import '../../../../../../../../test/helpers/finance_confirmation.dart';

import '../../../../../../../../test/features/cards/cards_samples.dart';

final GetIt getIt = GetIt.instance;

class _MockRepo extends Mock implements CardsRepository {}

class _MockLog extends Mock implements LoggingService {}


PaginatedResponse<T> page<T>(List<T> items)=>PaginatedResponse<T>(items:items,total:items.length,page:1,pageSize:20,totalPages:1);
void register(matrix.CaptureConfig cfg){
 late EntrySession session;
 setUp(()=>session=EntrySession(unlocked:true));tearDown(()async=>session.close());
 late _MockRepo repo;late _MockLog log;
 setUp((){
 registerFinanceConfirmation();repo=_MockRepo();log=_MockLog();
 when(()=>log.error(any(),any(),any())).thenReturn(null);
 getIt.registerSingleton<UiFeedbackService>(UiFeedbackService());getIt.registerSingleton<CardsRepository>(repo);
 when(repo.creationAccess).thenAnswer((_)async=>const CardCreationAccess(configured:true,customerReady:true,plan:'FREE',standardActive:0,ruleBasedActive:0,standardLimit:1,ruleBasedLimit:2,canCreateStandard:true,canCreateRuleBased:true,defaultBrand:'Verve',programmes:[CardProgramme(brand:'Verve',issueFee:'1000.00')]));
 when(()=>repo.availability(any())).thenAnswer((_)async=>const CardAvailability('NONE'));
 when(()=>repo.get('card_1')).thenAnswer((_)async=>sampleCard(maxSpendLimit:'1520.00'));
 when(()=>repo.locks(any())).thenAnswer((_)async=>[]);
 when(()=>repo.merchants(any())).thenAnswer((_)async=>[]);
 when(()=>repo.categories(any())).thenAnswer((_)async=>[]);
 when(()=>repo.history(any())).thenAnswer((_)async=>[sampleHistory(event:'resume'),sampleHistory(id:'h2',event:'pause')]);
 when(()=>repo.transactions('card_1')).thenAnswer((_)async=>page([sampleTransaction(),sampleTransaction(id:'t2',status:CardTransactionStatus.pending),sampleTransaction(id:'t3',status:CardTransactionStatus.fail)]));
 when(()=>repo.list(page:any(named:'page'),pageSize:any(named:'pageSize'),q:any(named:'q'),filter:any(named:'filter'))).thenAnswer((_)async=>page<CardDto>([]));
 when(()=>repo.merchantChoices(q:any(named:'q'),cursor:any(named:'cursor'))).thenAnswer((_)async=>{'items':[{'id':'verified-1','label':'Netflix','source':'CATALOG','descriptor':'NETFLIX'}],'nextCursor':null});
 addTearDown(getIt.reset);
 });
 Future<GlobalKey> mount(WidgetTester tester,Widget screen)async{
 await matrix.setupCapture(tester,cfg);final key=GlobalKey();
 await tester.pumpWidget(RepaintBoundary(key:key,child:MaterialApp(builder:(_,child)=>BlocProvider<SessionCubit>.value(value:session.cubit,child:child!),debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),scaffoldMessengerKey:AppGlobals.scaffoldMessengerKey,home:screen)));
 await tester.pumpAndSettle();return key;
 }
 for(final populated in [false,true]){
 testWidgets('Cards list ${populated?'populated':'empty'} capture',(tester)async{
 if(populated)when(()=>repo.list(page:any(named:'page'),pageSize:any(named:'pageSize'),q:any(named:'q'),filter:any(named:'filter'))).thenAnswer((_)async=>page([sampleCard(),sampleCard(id:'two',nickname:'Groceries')]));
 final cubit=CardsListCubit(repo,log);addTearDown(cubit.close);
 final key=await mount(tester,Scaffold(body:CardsScreen(cubit:cubit),bottomNavigationBar:BondeBottomNavBar(currentIndex:2,onDestinationSelected:(_){},onActionTap:(){})));
 await capture(tester,key,populated?'cards-list-filled':'cards-list-empty');
 if(populated){await tester.tap(find.byTooltip('Filter cards'));await tester.pumpAndSettle();await capture(tester,key,'cards-filter');}
 });}
 for(final variant in CardVariant.values){
 testWidgets('Card ${variant.name} details capture',(tester)async{
 final type=switch(variant){CardVariant.selfDestruct=>CardLockType.selfDestruct,CardVariant.merchantLocked=>CardLockType.merchant,CardVariant.timeLocked=>CardLockType.time,CardVariant.categoryLocked=>CardLockType.category,CardVariant.budgetLocked=>CardLockType.budget,_=>null};
 if(type!=null)when(()=>repo.locks('card_1')).thenAnswer((_)async=>[sampleLock(lockType:type,config:{'usageLimit':5,'usageCount':2,'start':'2027-01-01T10:00:00Z','end':'2027-01-10T21:00:00Z'})]);
 when(()=>repo.merchants('card_1')).thenAnswer((_)async=>[sampleMerchant(merchantName:'Netflix')]);
 when(()=>repo.categories('card_1')).thenAnswer((_)async=>[sampleCategory(category:CardRestrictedCategory.groceries)]);
 final cubit=CardDetailCubit(repo,log);addTearDown(cubit.close);
 final key=await mount(tester,CardDetailsScreen(cardId:'card_1',cubit:cubit));
 await capture(tester,key,'cards-detail-${variant.name}');
 await tester.scrollUntilVisible(find.text('Recent transaction'),100,scrollable:find.byType(Scrollable).first,maxScrolls:80);await tester.pumpAndSettle();
 await capture(tester,key,'cards-detail-${variant.name}-rules');
 });
 testWidgets('Card ${variant.name} creation rules and review capture',(tester)async{
 final cubit=CreateCardCubit(repo,log);addTearDown(cubit.close);
 final key=await mount(tester,CreateCardScreen(cubit:cubit));
 if(variant==CardVariant.standard)await capture(tester,key,'cards-create-types');
 cubit.selectVariant(variant);cubit.setNickname('Audit card');cubit.setMaxSpendLimit('1520');cubit.setMonthlyLimit('7000');cubit.setUsageLimit(5);
 cubit.setStart(DateTime(2027,1,1,10));cubit.setEnd(DateTime(2027,1,10,21));cubit.addMerchant('verified-1');cubit.labelMerchant('verified-1','Netflix');cubit.toggleCategory(CardRestrictedCategory.groceries);
 cubit.goTo(CreateCardStep.rules);await tester.pumpAndSettle();
 await capture(tester,key,'cards-create-${variant.name}-rules');
 cubit.goTo(CreateCardStep.review);await tester.pumpAndSettle();
 await capture(tester,key,'cards-create-${variant.name}-review');
 });}
 for(final action in CardConfirmationAction.values){
 testWidgets('Card ${action.name} confirmation capture',(tester)async{
 final key=await mount(tester,Scaffold(body:Builder(builder:(context)=>TextButton(onPressed:()=>showCardActionConfirmation(context,action),child:const Text('Open confirmation')))));
 await tester.tap(find.text('Open confirmation'));await tester.pumpAndSettle();
 await capture(tester,key,'cards-confirm-${action.name}');
 });}
 for(final history in [false,true]){
 testWidgets('Card ${history?'history':'transactions'} capture',(tester)async{
 final key=await mount(tester,history?CardActivityScreen.history(cardId:'card_1',repository:repo):CardActivityScreen.transactions(cardId:'card_1',repository:repo));
 await capture(tester,key,history?'cards-history':'cards-transactions');
 });}
 for(final retained in [false,true]){
 testWidgets('Card capacity retained=$retained capture',(tester)async{
 final access=CardCreationAccess(plan:'FREE',standardActive:1,ruleBasedActive:retained?6:2,standardLimit:1,ruleBasedLimit:2,canCreateStandard:false,canCreateRuleBased:false,retained:retained,subscriptionExpired:retained);
 final key=await mount(tester,Scaffold(body:Builder(builder:(context)=>TextButton(onPressed:()=>showCardCapacitySheet(context,access),child:const Text('Open capacity')))));
 await tester.tap(find.text('Open capacity'));await tester.pumpAndSettle();
 await capture(tester,key,retained?'cards-capacity-retained':'cards-capacity-free');
 });}
 for(final merchant in [true,false]){
 testWidgets('Card ${merchant?'merchant':'category'} picker capture',(tester)async{
 final key=await mount(tester,Scaffold(body:Builder(builder:(context)=>TextButton(onPressed:()=>merchant?showChooseMerchantSheet(context:context,selected:[],onToggle:(_){}):showChooseCategorySheet(context:context,selected:{},onToggle:(_){}),child:const Text('Open picker')))));
 await tester.tap(find.text('Open picker'));await tester.pumpAndSettle();await capture(tester,key,merchant?'cards-merchant-picker':'cards-category-picker');
 });}
 testWidgets('Card secure reveal opens on the first eye tap',(tester)async{
 var reveals=0;
 await mount(tester,Scaffold(body:SingleChildScrollView(child:AgentCardWidget(card:sampleCard(),variant:CardVariant.standard,onReveal:()=>reveals++))));
 await tester.tap(find.byTooltip('Reveal card details'));await tester.pumpAndSettle();expect(reveals,1);
 });
 testWidgets('Card edit rules capture',(tester)async{
 when(()=>repo.locks('card_1')).thenAnswer((_)async=>[sampleLock(config:{'usageLimit':5})]);
 final key=await mount(tester,EditCardRulesScreen(cardId:'card_1',repository:repo,log:log));await capture(tester,key,'cards-edit-rules');
 });

 for(final state in ['new','waiting','candidate','expired','bound']) {
 testWidgets('Merchant setup $state capture',(tester)async {
 when(()=>repo.enrollment('card_1')).thenAnswer((_)async=>state=='new'?{'status':'NONE'}:{'id':'enroll-fixture','status':state=='bound'?'BOUND':'PENDING','label':'Intended shop','expiresAt':state=='expired'?'2020-01-01T10:00:00Z':'2030-01-01T10:00:00Z','rulesVersion':1,'candidates':state=='candidate'?[{'id':'candidate-fixture','label':'Fixture merchant','country':'NG','descriptor':'FIXTURE SHOP','amount':'1200.00','currency':'NGN','requestType':'purchase'}]:[]});
 final key=await mount(tester,MerchantSetupScreen(card:sampleCard()));
 await capture(tester,key,'cards-merchant-setup-$state');
 }); }
 for(final status in [CardStatus.paused]) {
 testWidgets('Card ${status.name} lifecycle capture',(tester)async {
 when(()=>repo.get('card_1')).thenAnswer((_)async=>sampleCard(status:status));
 final cubit=CardDetailCubit(repo,log);addTearDown(cubit.close);
 final key=await mount(tester,CardDetailsScreen(cardId:'card_1',cubit:cubit));
 await capture(tester,key,'cards-detail-${status.name}');
 }); }
 testWidgets('responsive creation footer stays reachable above the keyboard',(tester)async {
 final cubit=CreateCardCubit(repo,log);addTearDown(cubit.close);
 await mount(tester,CreateCardScreen(cubit:cubit));
 cubit.selectVariant(CardVariant.standard);await tester.pumpAndSettle();
 await tester.tap(find.text('Continue'));await tester.pumpAndSettle();
 expect(cubit.state.step,CreateCardStep.rules);
 cubit.setNickname('Fixture card');cubit.setMaxSpendLimit('1500');await tester.pumpAndSettle();
 await tester.tap(find.text('Continue'));await tester.pumpAndSettle();
 expect(cubit.state.step,CreateCardStep.review);
 final target=find.text('Create Card').last;
 final rect=tester.getRect(target);
 expect(rect.bottom,lessThanOrEqualTo(tester.view.physicalSize.height-tester.view.viewInsets.bottom));
 expect(target.hitTestable(),findsOneWidget);
 expect(tester.takeException(),isNull);
 });
 testWidgets('responsive category search selects and dismisses once',(tester)async {
 var toggles=0;
 await mount(tester,Scaffold(body:Builder(builder:(context)=>TextButton(onPressed:()=>showChooseCategorySheet(context:context,selected:{},onToggle:(_)=>toggles++),child:const Text('Open picker')))));
 await tester.tap(find.text('Open picker'));await tester.pumpAndSettle();
 await tester.enterText(find.byType(TextField),'groc');await tester.pumpAndSettle();
 await tester.ensureVisible(find.text('Groceries'));await tester.pumpAndSettle();await tester.tap(find.text('Groceries'));await tester.pumpAndSettle();
 expect(toggles,1);
 await tester.tap(find.text('Done'));await tester.pumpAndSettle();
 expect(find.text('Choose Category'),findsNothing);
 expect(tester.takeException(),isNull);
 });
 testWidgets('Destroyed card capture',(tester)async{
 when(()=>repo.get('card_1')).thenAnswer((_)async=>sampleCard(status:CardStatus.cancelled));
 final cubit=CardDetailCubit(repo,log);addTearDown(cubit.close);
 final key=await mount(tester,CardDetailsScreen(cardId:'card_1',cubit:cubit));await capture(tester,key,'cards-detail-destroyed');
 });
}

const out='docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/22-agent-cards-complete/after';
Future<void> capture(WidgetTester t,GlobalKey key,String name)async{
 await t.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:40));});await t.pump();
 await t.runAsync(()async{final boundary=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;final im=await boundary.toImage(pixelRatio:1);final bytes=await im.toByteData(format:ui.ImageByteFormat.png);File('$out/${t.view.physicalSize.width.toInt()}x${t.view.physicalSize.height.toInt()}-${t.platformDispatcher.textScaleFactor.toStringAsFixed(1)}-k${t.view.viewInsets.bottom.toInt()}-$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());im.dispose();});
 expect(t.takeException(),isNull);
}
void main(){ setUpAll(loadFallbackFont);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/22-agent-cards-complete/after').createSync(recursive:true);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/22-agent-cards-complete/before').createSync(recursive:true);WidgetController.hitTestWarningShouldBeFatal=true;for(final cfg in matrix.configs){group(cfg.name,()=>register(cfg));}}
