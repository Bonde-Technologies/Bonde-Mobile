import '../../../../39-consolidated-final-mobile-fix/harness/sweep/capture_fonts.dart';
import 'dart:io';
import 'dart:async';
import 'package:bonde/core/notifications/push_service.dart';
import '../../../../../../../../test/helpers/fake_push_service.dart';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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
import '../../../../../../../../test/helpers/passcode_entry_fakes.dart';
import '../../../../21-ai-complete/harness/capture_before_test.dart' as matrix;
import 'package:bonde/features/notifications/notification_cubit.dart';
import 'package:bonde/features/notifications/data/notifications_repository.dart';
import 'package:bonde/features/notifications/data/notification_item.dart';
import 'package:bonde/features/notifications/presentation/notifications_screen.dart';
import 'package:bonde/features/notifications/presentation/notification_permission_screen.dart';
class Repo extends Mock implements NotificationsRepository {}
class Log extends Mock implements LoggingService {}
class BrokenPush extends FakePushService { @override Future<bool> requestPermission() async => throw StateError('permission unavailable'); }

const out='docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/24-notifications-complete/after';
List<NotificationItem> samples()=>[
 NotificationItem(id:'request',title:'Card purchase request',content:'A card purchase at Apple for USD 1200.00 needs your review.',status:NotificationStatus.unread,type:NotificationType.card,createdAt:DateTime.now().subtract(const Duration(minutes:2)),metadata:{'live':true,'entityType':'finance_authorization','entityId':'request','action':'finance.authorization.request'}),
 NotificationItem(id:'price',title:'Price Change Alert',content:'Your subscription price has changed. Review the details before renewal.',status:NotificationStatus.unread,type:NotificationType.system,createdAt:DateTime.now().subtract(const Duration(hours:1))),
 NotificationItem(id:'security',title:'Security Alert',content:'Review recent account activity if this was not you.',status:NotificationStatus.unread,type:NotificationType.system,createdAt:DateTime.now().subtract(const Duration(hours:3))),
 NotificationItem(id:'done',title:'Purchase completed',content:'Your recent transaction is available to review.',status:NotificationStatus.read,type:NotificationType.transaction,createdAt:DateTime.now().subtract(const Duration(days:1))),
];
void main(){ setUpAll(loadFallbackFont);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/24-notifications-complete/after').createSync(recursive:true);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/24-notifications-complete/before').createSync(recursive:true);WidgetController.hitTestWarningShouldBeFatal=true;for(final cfg in matrix.configs){group(cfg.name,(){
 late Repo repo;late EntrySession session;
 setUp((){session=EntrySession(unlocked:true);repo=Repo();GetIt.I.registerSingleton<UiFeedbackService>(UiFeedbackService());
 when(()=>repo.list(page:any(named:'page'),pageSize:any(named:'pageSize'),filter:any(named:'filter'))).thenAnswer((i)async{final items=samples().where((e)=>i.namedArguments[#filter]==null||e.isUnread).toList();return PaginatedResponse(items:items,total:i.namedArguments[#pageSize]==1?42:items.length,page:1,pageSize:20,totalPages:1);});

 });
 tearDown(()async{await session.close();await GetIt.I.reset();});
 Future<GlobalKey> mount(WidgetTester t,Widget child)async{await matrix.setupCapture(t,cfg);await ui.loadFontFromList(File('/home/pappy-coder/snap/flutter/common/flutter/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf').readAsBytesSync(),fontFamily:'Ahem');final k=GlobalKey();await t.pumpWidget(RepaintBoundary(key:k,child:MaterialApp(theme:BondeTheme.dark(),debugShowCheckedModeBanner:false,scaffoldMessengerKey:AppGlobals.scaffoldMessengerKey,builder:(_,child)=>BlocProvider<SessionCubit>.value(value:session.cubit,child:child!),home:child)));await t.pumpAndSettle();return k;}
 testWidgets('permission introduction',(t)async{final k=await mount(t,const NotificationPermissionScreen());await snap(t,k,'permission');await t.drag(find.byType(SingleChildScrollView).first,const Offset(0,-1400));await t.pumpAndSettle();await snap(t,k,'permission-actions');});
 testWidgets('feed all unread',(t)async{final c=NotificationCubit(repo,Log());addTearDown(c.close);final k=await mount(t,NotificationsScreen(cubit:c));await snap(t,k,'feed-all');await t.drag(find.byType(SingleChildScrollView).first,const Offset(0,-1000));await t.pumpAndSettle();await snap(t,k,'feed-lower');await t.tap(find.text('Unread').first);await t.pumpAndSettle();await snap(t,k,'feed-unread');});
 for(final state in ['empty','failure']){testWidgets('feed $state',(t)async{when(()=>repo.list(page:any(named:'page'),pageSize:any(named:'pageSize'),filter:any(named:'filter'))).thenAnswer((_)async{if(state=='failure')throw const ApiFailure(kind:FailureKind.network,message:'Unable to load notifications. Check your connection and try again.');return const PaginatedResponse<NotificationItem>(items:[],total:0,page:1,pageSize:20,totalPages:1);});final c=NotificationCubit(repo,Log());addTearDown(c.close);final k=await mount(t,NotificationsScreen(cubit:c));await snap(t,k,'feed-$state');});}

 testWidgets('permission retry',(t)async{GetIt.I.registerSingleton<PushService>(BrokenPush());final k=await mount(t,const NotificationPermissionScreen());await t.ensureVisible(find.text('Continue'));await t.pumpAndSettle();await t.tap(find.text('Continue'));await t.pumpAndSettle();await snap(t,k,'permission-error');});
 testWidgets('read alert keeps review',(t)async{when(()=>repo.list(page:any(named:'page'),pageSize:any(named:'pageSize'),filter:any(named:'filter'))).thenAnswer((_)async=>PaginatedResponse(items:[samples().first.copyWith(status:NotificationStatus.read)],total:0,page:1,pageSize:20,totalPages:1));final c=NotificationCubit(repo,Log());addTearDown(c.close);final k=await mount(t,NotificationsScreen(cubit:c));await snap(t,k,'read-approval');});
 testWidgets('read failure preserves notification',(t)async{when(()=>repo.markRead('request')).thenThrow(const ApiFailure(kind:FailureKind.network,message:'Unable to mark this notification as read. Please try again.'));final c=NotificationCubit(repo,Log());addTearDown(c.close);final k=await mount(t,NotificationsScreen(cubit:c));await c.markRead(samples().first);await t.pumpAndSettle();await snap(t,k,'read-error');});
 testWidgets('count outage',(t)async{when(()=>repo.list(page:1,pageSize:1,filter:'status:UNREAD')).thenThrow(const ApiFailure(kind:FailureKind.network,message:'Offline'));final c=NotificationCubit(repo,Log());addTearDown(c.close);final k=await mount(t,NotificationsScreen(cubit:c));await snap(t,k,'count-unavailable');});
 testWidgets('read all busy',(t)async{final gate=Completer<MarkAllReadResult>();when(repo.markAllRead).thenAnswer((_)=>gate.future);final c=NotificationCubit(repo,Log());addTearDown(c.close);final k=await mount(t,NotificationsScreen(cubit:c));await t.tap(find.byTooltip('Notification actions'));await t.pumpAndSettle();await t.tap(find.text('Mark all as read'));await t.pumpAndSettle();await snap(t,k,'read-all-pending');gate.complete(const MarkAllReadResult(updated:42));await t.pumpAndSettle();});
 testWidgets('full generic message',(t)async{final i=samples()[1];when(()=>repo.markRead(i.id)).thenAnswer((_)async=>i.copyWith(status:NotificationStatus.read));final c=NotificationCubit(repo,Log());addTearDown(c.close);final k=await mount(t,NotificationsScreen(cubit:c));await t.ensureVisible(find.text('Price Change Alert'));await t.pumpAndSettle();await t.tap(find.text('Price Change Alert'));await t.pumpAndSettle();await snap(t,k,'message-detail');});

 for(final scenario in ['pending','failure']){testWidgets('pagination $scenario',(t)async{final gate=Completer<PaginatedResponse<NotificationItem>>();when(()=>repo.list(page:1,pageSize:20,filter:null)).thenAnswer((_)async=>PaginatedResponse(items:[samples().last],total:42,page:1,pageSize:20,totalPages:3));when(()=>repo.list(page:2,pageSize:20,filter:null)).thenAnswer((_)async{if(scenario=='failure')throw const ApiFailure(kind:FailureKind.network,message:'Unable to load more notifications.');return gate.future;});final c=NotificationCubit(repo,Log());addTearDown(c.close);final k=await mount(t,NotificationsScreen(cubit:c));await t.ensureVisible(find.text('Load more'));await t.pumpAndSettle();final state=c.state as NotificationsLoaded;if(!state.loadingMore && state.error==null){await t.tap(find.text('Load more'));await t.pumpAndSettle();}await t.ensureVisible(find.text(scenario=='pending'?'Loading more…':'Refresh notifications'));await t.pumpAndSettle();await snap(t,k,'pagination-$scenario');if(scenario=='pending'){gate.complete(const PaginatedResponse(items:[],total:42,page:2,pageSize:20,totalPages:2));await t.pumpAndSettle();}});}
 });}}
Future<void> snap(WidgetTester t,GlobalKey key,String scene)async{await t.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:30));});await t.pump();await t.runAsync(()async{final im=await (key.currentContext!.findRenderObject()! as RenderRepaintBoundary).toImage(pixelRatio:1);final data=await im.toByteData(format:ui.ImageByteFormat.png);File('$out/${t.view.physicalSize.width.toInt()}x${t.view.physicalSize.height.toInt()}-${t.platformDispatcher.textScaleFactor.toStringAsFixed(1)}-k${t.view.viewInsets.bottom.toInt()}-$scene.png').writeAsBytesSync(data!.buffer.asUint8List());im.dispose();});expect(t.takeException(),isNull);}
