import 'package:bonde/features/cards/presentation/widgets/agent_card_widget.dart';
import 'package:bonde/features/cards/presentation/widgets/choose_merchant_sheet.dart';
import 'package:bonde/features/cards/presentation/widgets/choose_category_sheet.dart';
import 'entry_audit_test.dart' as entry;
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


import '/home/pappy-coder/Projects/bonde/Bonde-Mobile/test/helpers/finance_confirmation.dart';

import '/home/pappy-coder/Projects/bonde/Bonde-Mobile/test/features/cards/cards_samples.dart';

final GetIt getIt = GetIt.instance;

class _MockRepo extends Mock implements CardsRepository {}

class _MockLog extends Mock implements LoggingService {}


PaginatedResponse<T> page<T>(List<T> items)=>PaginatedResponse<T>(items:items,total:items.length,page:1,pageSize:20,totalPages:1);
void main(){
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
 await entry.setup(tester);final key=GlobalKey();
 await tester.pumpWidget(RepaintBoundary(key:key,child:MaterialApp(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),scaffoldMessengerKey:AppGlobals.scaffoldMessengerKey,home:screen)));
 await tester.pumpAndSettle();return key;
 }
 for(final populated in [false,true]){
 testWidgets('Cards list ${populated?'populated':'empty'} capture',(tester)async{
 if(populated)when(()=>repo.list(page:any(named:'page'),pageSize:any(named:'pageSize'),q:any(named:'q'),filter:any(named:'filter'))).thenAnswer((_)async=>page([sampleCard(),sampleCard(id:'two',nickname:'Groceries')]));
 final cubit=CardsListCubit(repo,log);addTearDown(cubit.close);
 final key=await mount(tester,Scaffold(body:CardsScreen(cubit:cubit),bottomNavigationBar:BondeBottomNavBar(currentIndex:2,onDestinationSelected:(_){},onActionTap:(){})));
 await entry.capture(tester,key,populated?'cards-list-filled':'cards-list-empty');
 if(populated){await tester.tap(find.byTooltip('Filter cards'));await tester.pumpAndSettle();await entry.capture(tester,key,'cards-filter');}
 });}
 for(final variant in CardVariant.values){
 testWidgets('Card ${variant.name} details capture',(tester)async{
 final type=switch(variant){CardVariant.selfDestruct=>CardLockType.selfDestruct,CardVariant.merchantLocked=>CardLockType.merchant,CardVariant.timeLocked=>CardLockType.time,CardVariant.categoryLocked=>CardLockType.category,CardVariant.budgetLocked=>CardLockType.budget,_=>null};
 if(type!=null)when(()=>repo.locks('card_1')).thenAnswer((_)async=>[sampleLock(lockType:type,config:{'usageLimit':5,'usageCount':2,'start':'2027-01-01T10:00:00Z','end':'2027-01-10T21:00:00Z'})]);
 when(()=>repo.merchants('card_1')).thenAnswer((_)async=>[sampleMerchant(merchantName:'Netflix')]);
 when(()=>repo.categories('card_1')).thenAnswer((_)async=>[sampleCategory(category:CardRestrictedCategory.groceries)]);
 final cubit=CardDetailCubit(repo,log);addTearDown(cubit.close);
 final key=await mount(tester,CardDetailsScreen(cardId:'card_1',cubit:cubit));
 await entry.capture(tester,key,'cards-detail-${variant.name}');
 await tester.ensureVisible(find.text('Recent transaction'));await tester.pumpAndSettle();
 await entry.capture(tester,key,'cards-detail-${variant.name}-rules');
 });
 testWidgets('Card ${variant.name} creation rules and review capture',(tester)async{
 final cubit=CreateCardCubit(repo,log);addTearDown(cubit.close);
 final key=await mount(tester,CreateCardScreen(cubit:cubit));
 if(variant==CardVariant.standard)await entry.capture(tester,key,'cards-create-types');
 cubit.selectVariant(variant);cubit.setNickname('Audit card');cubit.setMaxSpendLimit('1520');cubit.setMonthlyLimit('7000');cubit.setUsageLimit(5);
 cubit.setStart(DateTime(2027,1,1,10));cubit.setEnd(DateTime(2027,1,10,21));cubit.addMerchant('verified-1');cubit.labelMerchant('verified-1','Netflix');cubit.toggleCategory(CardRestrictedCategory.groceries);
 cubit.goTo(CreateCardStep.rules);await tester.pumpAndSettle();
 await entry.capture(tester,key,'cards-create-${variant.name}-rules');
 cubit.goTo(CreateCardStep.review);await tester.pumpAndSettle();
 await entry.capture(tester,key,'cards-create-${variant.name}-review');
 });}
 for(final action in CardConfirmationAction.values){
 testWidgets('Card ${action.name} confirmation capture',(tester)async{
 final key=await mount(tester,Scaffold(body:Builder(builder:(context)=>TextButton(onPressed:()=>showCardActionConfirmation(context,action),child:const Text('Open confirmation')))));
 await tester.tap(find.text('Open confirmation'));await tester.pumpAndSettle();
 await entry.capture(tester,key,'cards-confirm-${action.name}');
 });}
 for(final history in [false,true]){
 testWidgets('Card ${history?'history':'transactions'} capture',(tester)async{
 final key=await mount(tester,history?CardActivityScreen.history(cardId:'card_1',repository:repo):CardActivityScreen.transactions(cardId:'card_1',repository:repo));
 await entry.capture(tester,key,history?'cards-history':'cards-transactions');
 });}
 for(final retained in [false,true]){
 testWidgets('Card capacity retained=$retained capture',(tester)async{
 final access=CardCreationAccess(plan:'FREE',standardActive:1,ruleBasedActive:retained?6:2,standardLimit:1,ruleBasedLimit:2,canCreateStandard:false,canCreateRuleBased:false,retained:retained,subscriptionExpired:retained);
 final key=await mount(tester,Scaffold(body:Builder(builder:(context)=>TextButton(onPressed:()=>showCardCapacitySheet(context,access),child:const Text('Open capacity')))));
 await tester.tap(find.text('Open capacity'));await tester.pumpAndSettle();
 await entry.capture(tester,key,retained?'cards-capacity-retained':'cards-capacity-free');
 });}
 for(final merchant in [true,false]){
 testWidgets('Card ${merchant?'merchant':'category'} picker capture',(tester)async{
 final key=await mount(tester,Scaffold(body:Builder(builder:(context)=>TextButton(onPressed:()=>merchant?showChooseMerchantSheet(context:context,selected:[],onToggle:(_){}):showChooseCategorySheet(context:context,selected:{},onToggle:(_){}),child:const Text('Open picker')))));
 await tester.tap(find.text('Open picker'));await tester.pumpAndSettle();await entry.capture(tester,key,merchant?'cards-merchant-picker':'cards-category-picker');
 });}
 testWidgets('Card secure reveal callback follows second eye tap',(tester)async{
 var reveals=0;
 await mount(tester,Scaffold(body:AgentCardWidget(card:sampleCard(),variant:CardVariant.standard,onReveal:()=>reveals++)));
 await tester.tap(find.byTooltip('Hide card details'));await tester.pumpAndSettle();expect(reveals,0);
 await tester.tap(find.byTooltip('Show card details'));await tester.pumpAndSettle();expect(reveals,1);
 });
 testWidgets('Card edit rules capture',(tester)async{
 when(()=>repo.locks('card_1')).thenAnswer((_)async=>[sampleLock(config:{'usageLimit':5})]);
 final key=await mount(tester,EditCardRulesScreen(cardId:'card_1',repository:repo,log:log));await entry.capture(tester,key,'cards-edit-rules');
 });
 testWidgets('Destroyed card capture',(tester)async{
 when(()=>repo.get('card_1')).thenAnswer((_)async=>sampleCard(status:CardStatus.cancelled));
 final cubit=CardDetailCubit(repo,log);addTearDown(cubit.close);
 final key=await mount(tester,CardDetailsScreen(cardId:'card_1',cubit:cubit));await entry.capture(tester,key,'cards-detail-destroyed');
 });
}
