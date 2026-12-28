import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:get_it/get_it.dart';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/passcode/presentation/enter_passcode_screen.dart';
import '../../../../../../test/helpers/finance_confirmation.dart';
import '../../../../../../test/helpers/passcode_entry_fakes.dart';
import '../../21-ai-complete/harness/capture_before_test.dart' as matrix;
import 'before/lib/features/approvals/approval_center_cubit.dart';
import 'before/lib/features/approvals/approval_detail_cubit.dart';
import 'before/lib/features/approvals/data/approval_item.dart';
import 'before/lib/features/approvals/data/approvals_repository.dart';
import 'before/lib/features/approvals/presentation/approval_center_screen.dart';
import 'before/lib/features/approvals/presentation/approval_detail_screen.dart';
import 'approval_samples.dart';
class Repo extends Mock implements ApprovalsRepository {}
class Log extends Mock implements LoggingService {}
final services=GetIt.instance;
PaginatedResponse<ApprovalItem> page(List<ApprovalItem> items)=>PaginatedResponse(items:items,total:items.length,page:1,pageSize:20,totalPages:1);
List<ApprovalItem> fixtures()=>[
 sampleApproval(description:'Canva Pro',frequency:ApprovalFrequency.monthly,isRecurring:true,notes:'Requested for brand kit and marketing assets.').copyWith(createdAt:DateTime.now().subtract(const Duration(minutes:10))),
 sampleApproval(id:'approved',description:'AWS Hosting',status:ApprovalStatus.approved,frequency:ApprovalFrequency.monthly,isRecurring:true,amount:'49.00',notes:'Renewal request for the staging server.').copyWith(createdAt:DateTime.now().subtract(const Duration(hours:1))),
 sampleApproval(id:'declined',description:'Udemy Course',status:ApprovalStatus.declined,amount:'19.99').copyWith(createdAt:DateTime.now().subtract(const Duration(days:1)))];
void register(matrix.CaptureConfig cfg){
 late Repo repo;late Log log;late EntrySession session;
 setUp((){
 final old=FlutterError.onError;FlutterError.onError=(d){if(d.exceptionAsString().contains('overflowed')){File('$out/render-notes.log').writeAsStringSync('${cfg.name}: ${d.exceptionAsString()}\n',mode:FileMode.append);}else{old?.call(d);}};addTearDown(()=>FlutterError.onError=old);
 session=EntrySession(unlocked:true);registerFinanceConfirmation();repo=Repo();log=Log();
 when(()=>log.error(any(),any(),any())).thenReturn(null);services.registerSingleton<UiFeedbackService>(UiFeedbackService());
 when(()=>repo.list(page:any(named:'page'),pageSize:any(named:'pageSize'),filter:any(named:'filter'))).thenAnswer((call)async{final filter=call.namedArguments[#filter] as String?;return page(fixtures().where((i)=>filter==null||filter.endsWith(i.status.name.toUpperCase())).toList());});
 });
 tearDown(()async{await session.close();await services.reset();});
 Future<GlobalKey> mount(WidgetTester t,Widget child,{bool settle=true})async{
 await matrix.setupCapture(t,cfg);final key=GlobalKey();
 await t.pumpWidget(RepaintBoundary(key:key,child:MaterialApp(debugShowCheckedModeBanner:false,builder:(_,child)=>BlocProvider<SessionCubit>.value(value:session.cubit,child:child!),theme:BondeTheme.dark(),scaffoldMessengerKey:AppGlobals.scaffoldMessengerKey,home:child)));
 if(settle){await t.pumpAndSettle();}else{await t.pump(const Duration(milliseconds:200));}return key;
 }
 testWidgets('list all status tabs',(t)async{
 final cubit=ApprovalCenterCubit(repo,log);addTearDown(cubit.close);final key=await mount(t,ApprovalCenterScreen(cubit:cubit));
 await snap(t,key,'approval-list-all');
 for(final label in ['Pending','Approved','Declined']){await t.tap(find.text(label).first);await t.pumpAndSettle();await snap(t,key,'approval-list-${label.toLowerCase()}');}
 });
 for(final state in ['empty','failure','loading']){
 testWidgets('list $state',(t)async{
 final gate=Completer<PaginatedResponse<ApprovalItem>>();
 when(()=>repo.list(page:any(named:'page'),pageSize:any(named:'pageSize'),filter:any(named:'filter'))).thenAnswer((_)async{if(state=='failure')throw const ApiFailure(kind:FailureKind.network,message:'Unable to load approvals.');return state=='loading'?gate.future:page([]);});
 final cubit=ApprovalCenterCubit(repo,log);addTearDown(cubit.close);final key=await mount(t,ApprovalCenterScreen(cubit:cubit),settle:state!='loading');await snap(t,key,'approval-list-$state');
 if(state=='loading'){gate.complete(page([]));await t.pumpAndSettle();}
 });}
 for(final kind in ApprovalKind.values){
 testWidgets('${kind.name} detail and actions',(t)async{
 final item=sampleApproval(description:kind==ApprovalKind.purchase?'Udemy Course':kind==ApprovalKind.subscription?'Canva Pro':'Adobe Stock',amount:kind==ApprovalKind.purchase?'19.99':'29.99',frequency:kind==ApprovalKind.purchase?ApprovalFrequency.oneTime:ApprovalFrequency.monthly,isRecurring:kind!=ApprovalKind.purchase,renewalDate:kind==ApprovalKind.renewal?DateTime(2027,1,15):null,thresholdWarning:kind==ApprovalKind.securityReview,notes:'Review the merchant and amount before allowing a retry.');
 when(()=>repo.get('approval_1')).thenAnswer((_)async=>item);
 final cubit=ApprovalDetailCubit(repo,log);addTearDown(cubit.close);final key=await mount(t,ApprovalDetailScreen(approvalId:'approval_1',cubit:cubit));
 await snap(t,key,'approval-${kind.name}-detail');
 final label=kind==ApprovalKind.securityReview?'Verify & Approve':'Approve Request';await t.ensureVisible(find.text(label));await t.pumpAndSettle();await snap(t,key,'approval-${kind.name}-actions');
 if(kind==ApprovalKind.securityReview){await t.tap(find.text(label));await t.pumpAndSettle();expect(find.byType(EnterPasscodeScreen),findsOneWidget);await snap(t,key,'approval-passcode');}
 });}
 for(final status in [ApprovalStatus.approved,ApprovalStatus.declined]){
 testWidgets('${status.name} decision detail',(t)async{
 when(()=>repo.get('approval_1')).thenAnswer((_)async=>sampleApproval(status:status,description:'Canva Pro'));
 final cubit=ApprovalDetailCubit(repo,log);addTearDown(cubit.close);final key=await mount(t,ApprovalDetailScreen(approvalId:'approval_1',cubit:cubit));await snap(t,key,'approval-detail-${status.name}');
 });}
 testWidgets('flagged pending feed',(t)async{
 when(()=>repo.list(page:any(named:'page'),pageSize:any(named:'pageSize'),filter:any(named:'filter'))).thenAnswer((_)async=>page([sampleApproval(thresholdWarning:true,description:'Card purchase',amount:'1200.00')]));
 final cubit=ApprovalCenterCubit(repo,log);addTearDown(cubit.close);final key=await mount(t,ApprovalCenterScreen(cubit:cubit));await snap(t,key,'approval-flagged-feed');
 });
 testWidgets('actual card authorization detail',(t)async{
 when(()=>repo.get('approval_1')).thenAnswer((_)async=>sampleApproval(description:'Card purchase',amount:'1200.00',thresholdWarning:true,notes:'Approval permits one matching merchant retry within five minutes. It does not complete a purchase.'));
 final cubit=ApprovalDetailCubit(repo,log);addTearDown(cubit.close);final key=await mount(t,ApprovalDetailScreen(approvalId:'approval_1',cubit:cubit));await snap(t,key,'approval-actual-authorization-detail');await t.ensureVisible(find.text('Verify & Approve'));await t.pumpAndSettle();await snap(t,key,'approval-actual-authorization-actions');
 });
 testWidgets('detail failure',(t)async{
 when(()=>repo.get('approval_1')).thenThrow(const ApiFailure(kind:FailureKind.network,message:'Unable to load this request.'));
 final cubit=ApprovalDetailCubit(repo,log);addTearDown(cubit.close);final key=await mount(t,ApprovalDetailScreen(approvalId:'approval_1',cubit:cubit));await snap(t,key,'approval-detail-failure');
 });
}
const out='docs/ui-audit/mobile/segments/23-approval-center-complete/before';
Future<void> snap(WidgetTester t,GlobalKey key,String name)async{
 await t.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:30));});await t.pump();
 await t.runAsync(()async{final boundary=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;final im=await boundary.toImage(pixelRatio:1);final bytes=await im.toByteData(format:ui.ImageByteFormat.png);File('$out/${t.view.physicalSize.width.toInt()}x${t.view.physicalSize.height.toInt()}-${t.platformDispatcher.textScaleFactor.toStringAsFixed(1)}-k${t.view.viewInsets.bottom.toInt()}-$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());im.dispose();});
 final e=t.takeException();if(e!=null)File('$out/render-notes.log').writeAsStringSync('$name: $e\n',mode:FileMode.append);
}
void main(){for(final cfg in matrix.configs){group(cfg.name,()=>register(cfg));}}
