import 'package:bonde/features/approvals/presentation/widgets/approval_card.dart';
import 'entry_audit_test.dart' as entry;
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/features/approvals/approval_center_cubit.dart';
import 'package:bonde/features/approvals/presentation/approval_center_screen.dart';
import 'package:bonde/features/passcode/presentation/enter_passcode_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/approvals/approval_detail_cubit.dart';
import 'package:bonde/features/approvals/data/approval_item.dart';
import 'package:bonde/features/approvals/data/approvals_repository.dart';
import 'package:bonde/features/approvals/presentation/approval_detail_screen.dart';
import 'package:bonde/features/approvals/presentation/widgets/approval_action_buttons.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';

import '/home/pappy-coder/Projects/bonde/Bonde-Mobile/test/helpers/finance_confirmation.dart';

import '/home/pappy-coder/Projects/bonde/Bonde-Mobile/test/features/approvals/approval_samples.dart';

final GetIt getIt = GetIt.instance;

class _MockRepo extends Mock implements ApprovalsRepository {}

class _MockLog extends Mock implements LoggingService {}


List<ApprovalItem> fixtures()=>[
 sampleApproval(description:'Canva Pro',frequency:ApprovalFrequency.monthly,isRecurring:true,notes:'Requested by Design Team for brand kit & marketing assets.').copyWith(createdAt:DateTime.now().subtract(const Duration(minutes:10))),
 sampleApproval(id:'approved',description:'AWS Hosting',status:ApprovalStatus.approved,frequency:ApprovalFrequency.monthly,isRecurring:true,amount:'49.00',notes:'Automatic renewal for staging environment server scale.').copyWith(createdAt:DateTime.now().subtract(const Duration(hours:1))),
 sampleApproval(id:'declined',description:'Udemy Course',status:ApprovalStatus.declined,amount:'19.99',notes:'Course request.').copyWith(createdAt:DateTime.now().subtract(const Duration(days:1))),
 ];
PaginatedResponse<ApprovalItem> page(List<ApprovalItem> items)=>PaginatedResponse(items:items,total:items.length,page:1,pageSize:20,totalPages:1);
void main(){
 late _MockRepo repo;late _MockLog log;
 setUp((){
 registerFinanceConfirmation();repo=_MockRepo();log=_MockLog();
 when(()=>log.error(any(),any(),any())).thenReturn(null);
 getIt.registerSingleton<UiFeedbackService>(UiFeedbackService());
 when(()=>repo.list(page:any(named:'page'),pageSize:any(named:'pageSize'),filter:any(named:'filter'))).thenAnswer((call)async{
 final filter=call.namedArguments[#filter] as String?;
 final items=fixtures();return page(filter==null?items:items.where((i)=>filter.endsWith(i.status.name.toUpperCase())).toList());
 });
 addTearDown(getIt.reset);
 });
 Future<GlobalKey> mount(WidgetTester tester,Widget child)async{
 await entry.setup(tester);final key=GlobalKey();
 await tester.pumpWidget(RepaintBoundary(key:key,child:MaterialApp(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),scaffoldMessengerKey:AppGlobals.scaffoldMessengerKey,home:child)));
 await tester.pumpAndSettle();return key;
 }
 testWidgets('Approval list tabs capture actual filtered records',(tester)async{
 final cubit=ApprovalCenterCubit(repo,log);addTearDown(cubit.close);final key=await mount(tester,ApprovalCenterScreen(cubit:cubit));
 await entry.capture(tester,key,'approvals-list-all');
 for(final label in ['Pending','Approved','Declined']){
 await tester.tap(find.text(label).first);await tester.pumpAndSettle();await entry.capture(tester,key,'approvals-list-${label.toLowerCase()}');
 }
 });
 for(final kind in ApprovalKind.values){
 testWidgets('Approval ${kind.name} detail capture',(tester)async{
 final item=sampleApproval(description:kind==ApprovalKind.purchase?'Udemy Course':kind==ApprovalKind.subscription?'Canva Pro':'Adobe Stock',amount:kind==ApprovalKind.purchase?'19.99':'29.99',frequency:kind==ApprovalKind.purchase?ApprovalFrequency.oneTime:ApprovalFrequency.monthly,isRecurring:kind!=ApprovalKind.purchase,renewalDate:kind==ApprovalKind.renewal?DateTime(2027,1,15):null,thresholdWarning:kind==ApprovalKind.securityReview,notes:'Review the merchant and amount before allowing a retry.');
 when(()=>repo.get('approval_1')).thenAnswer((_)async=>item);
 final cubit=ApprovalDetailCubit(repo,log);addTearDown(cubit.close);final key=await mount(tester,ApprovalDetailScreen(approvalId:'approval_1',cubit:cubit));
 await entry.capture(tester,key,'approvals-${kind.name}-detail');
 final label=kind==ApprovalKind.securityReview?'Verify & Approve':'Approve Request';await tester.ensureVisible(find.text(label));await tester.pumpAndSettle();
 await entry.capture(tester,key,'approvals-${kind.name}-actions');
 expect(find.text('Modify'),findsNothing);expect(find.text('Modify Budget'),findsNothing);
 if(kind==ApprovalKind.securityReview){
 await tester.tap(find.text('Verify & Approve'));await tester.pumpAndSettle();
 expect(tester.widget<EnterPasscodeScreen>(find.byType(EnterPasscodeScreen)).allowBiometrics,false);
 await entry.capture(tester,key,'approvals-security-passcode');
 }
 });}
 for(final status in [ApprovalStatus.approved,ApprovalStatus.declined]){
 testWidgets('Approval ${status.name} detail capture',(tester)async{
 when(()=>repo.get('approval_1')).thenAnswer((_)async=>sampleApproval(description:'Canva Pro',status:status));
 final cubit=ApprovalDetailCubit(repo,log);addTearDown(cubit.close);final key=await mount(tester,ApprovalDetailScreen(approvalId:'approval_1',cubit:cubit));
 await entry.capture(tester,key,'approvals-detail-${status.name}');expect(find.byType(ApprovalActionButtons),findsNothing);
 });}
 testWidgets('Pending tab retains an approval after its status changes',(tester)async{
 final cubit=ApprovalCenterCubit(repo,log);addTearDown(cubit.close);final key=await mount(tester,ApprovalCenterScreen(cubit:cubit));
 await tester.tap(find.text('Pending').first);await tester.pumpAndSettle();
 final item=(cubit.state as ApprovalCenterLoaded).items.single;
 when(()=>repo.decide(id:item.id,approve:true,passcode:'1234')).thenAnswer((_)async=>item.copyWith(status:ApprovalStatus.approved));
 expect(await cubit.decide(item,approve:true,passcode:'1234'),true);await tester.pumpAndSettle();
 expect((cubit.state as ApprovalCenterLoaded).items.single.status,ApprovalStatus.approved);
 expect(find.text('APPROVED'),findsOneWidget);
 await entry.capture(tester,key,'approvals-pending-after-approval');
 });
 testWidgets('Returning from decided detail retains stale list status',(tester)async{
 await entry.setup(tester);final key=GlobalKey();var current=sampleApproval(description:'Canva Pro');
 when(()=>repo.list(page:any(named:'page'),pageSize:any(named:'pageSize'),filter:any(named:'filter'))).thenAnswer((_)async=>page([current]));
 when(()=>repo.get('approval_1')).thenAnswer((_)async=>current);
 when(()=>repo.decide(id:'approval_1',approve:true,passcode:'1234')).thenAnswer((_)async{current=current.copyWith(status:ApprovalStatus.approved);return current;});
 final list=ApprovalCenterCubit(repo,log),detail=ApprovalDetailCubit(repo,log);addTearDown(list.close);addTearDown(detail.close);
 final router=GoRouter(initialLocation:AppRoutes.approvals,routes:[GoRoute(path:AppRoutes.approvals,builder:(_,_)=>ApprovalCenterScreen(cubit:list)),GoRoute(path:AppRoutes.approvalDetail,builder:(_,state)=>ApprovalDetailScreen(approvalId:state.pathParameters['id']!,cubit:detail))]);addTearDown(router.dispose);
 await tester.pumpWidget(RepaintBoundary(key:key,child:MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),routerConfig:router)));await tester.pumpAndSettle();
 await tester.tap(find.text('Canva Pro'));await tester.pumpAndSettle();expect(await detail.decide(approve:true,passcode:'1234'),true);await tester.pumpAndSettle();
 router.pop();await tester.pumpAndSettle();
 expect(current.status,ApprovalStatus.approved);expect(tester.widget<ApprovalCard>(find.byType(ApprovalCard)).item.status,ApprovalStatus.pending);
 await entry.capture(tester,key,'approvals-return-stale-list');
 });
 testWidgets('Decided list cards retain waiting-for-decision fallback copy',(tester)async{
 final key=await mount(tester,Scaffold(body:SingleChildScrollView(child:Column(children:[for(final status in [ApprovalStatus.approved,ApprovalStatus.declined])ApprovalCard(item:sampleApproval(status:status,notes:null))]))));
 expect(find.text('This approval is waiting for your decision.'),findsNWidgets(2));
 await entry.capture(tester,key,'approvals-decided-fallback-copy');
 });
 testWidgets('Approval list empty capture',(tester)async{
 when(()=>repo.list(page:any(named:'page'),pageSize:any(named:'pageSize'),filter:any(named:'filter'))).thenAnswer((_)async=>page([]));
 final cubit=ApprovalCenterCubit(repo,log);addTearDown(cubit.close);final key=await mount(tester,ApprovalCenterScreen(cubit:cubit));await entry.capture(tester,key,'approvals-list-empty');
 });
 testWidgets('Approval row opens its loaded detail route',(tester)async{
 await entry.setup(tester);final list=ApprovalCenterCubit(repo,log),detail=ApprovalDetailCubit(repo,log);addTearDown(list.close);addTearDown(detail.close);
 when(()=>repo.get('approval_1')).thenAnswer((_)async=>sampleApproval(description:'Canva Pro'));
 final router=GoRouter(initialLocation:AppRoutes.approvals,routes:[GoRoute(path:AppRoutes.approvals,builder:(_,_)=>ApprovalCenterScreen(cubit:list)),GoRoute(path:AppRoutes.approvalDetail,builder:(_,state)=>ApprovalDetailScreen(approvalId:state.pathParameters['id']!,cubit:detail))]);addTearDown(router.dispose);
 await tester.pumpWidget(MaterialApp.router(theme:BondeTheme.dark(),routerConfig:router));await tester.pumpAndSettle();
 await tester.tap(find.text('Canva Pro'));await tester.pumpAndSettle();expect(find.text('Purchase Approval'),findsOneWidget);expect(find.text('Payment Details'),findsOneWidget);
 });
}
