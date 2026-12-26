import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'entry_audit_test.dart' as entry;
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/notifications/data/notification_item.dart';
import 'package:bonde/features/notifications/data/notifications_repository.dart';
import 'package:bonde/features/notifications/notification_cubit.dart';
import 'package:bonde/features/notifications/presentation/notification_card.dart';
import 'package:bonde/features/notifications/presentation/notification_icon.dart';
import 'package:bonde/features/notifications/presentation/notification_permission_screen.dart';
import 'package:bonde/features/notifications/presentation/notifications_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
class Repo extends Mock implements NotificationsRepository {}
class Log extends Mock implements LoggingService {}
final di=GetIt.instance;
NotificationItem item(String id,String title,String content,{bool read=false,NotificationType type=NotificationType.system,Map<String,dynamic>? metadata,int minutes=2})=>NotificationItem(id:id,title:title,content:content,status:read?NotificationStatus.read:NotificationStatus.unread,type:type,metadata:metadata,createdAt:DateTime.now().subtract(Duration(minutes:minutes)));
List<NotificationItem> fixtures()=>[
item('approval','Netflix Subscription','MacBook Pro M4 – \$2,499.00 awaiting your approval',type:NotificationType.transaction,metadata:{'live':true,'action':'finance.authorization.request','entityType':'finance_authorization','entityId':'approval-audit'}),
item('purchase','Purchase Completed','Adobe Creative Suite subscription activated successfully',type:NotificationType.transaction,minutes:60),
item('failure','Payment Failed','Netflix subscription renewal declined. Update payment method.',type:NotificationType.transaction,minutes:180),
item('renewal','Upcoming Renewal','Slack Business plan renews in 3 days – \$12.50/mo',read:true,minutes:1440),
item('price','Price Change Alert','Figma Organization plan increasing from \$45 to \$55/seat next billing cycle',read:true,minutes:1440),
item('security','Security Alert','New device login detected',read:true,minutes:1440),
];
PaginatedResponse<NotificationItem> page(List<NotificationItem> items,{int? total,int pages=1})=>PaginatedResponse(items:items,total:total??items.length,page:1,pageSize:20,totalPages:pages);
void main(){
late Repo repo;late Log log;late NotificationCubit cubit;
setUp((){
repo=Repo();log=Log();when(()=>log.error(any(),any(),any())).thenReturn(null);
when(()=>repo.list(page:any(named:'page'),pageSize:any(named:'pageSize'),filter:any(named:'filter'),q:any(named:'q'))).thenAnswer((call)async=>page(call.namedArguments[#filter]=='status:UNREAD'?fixtures().where((i)=>i.isUnread).toList():fixtures()));
when(()=>repo.markRead(any())).thenAnswer((call)async=>fixtures().firstWhere((i)=>i.id==call.positionalArguments[0]).copyWith(status:NotificationStatus.read));
di.registerSingleton<UiFeedbackService>(UiFeedbackService());cubit=NotificationCubit(repo,log);
addTearDown(()async{await cubit.close();await di.reset();});
});
Future<GlobalKey> mount(WidgetTester tester,Widget screen,{bool settle=true})async{await entry.setup(tester);final key=GlobalKey();await tester.pumpWidget(RepaintBoundary(key:key,child:MaterialApp(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),scaffoldMessengerKey:AppGlobals.scaffoldMessengerKey,home:screen)));if(settle){await tester.pumpAndSettle();}else{await tester.pump();await tester.pump(const Duration(milliseconds:500));}return key;}
testWidgets('Capture permission introduction',(tester)async{final key=await mount(tester,const NotificationPermissionScreen());await entry.capture(tester,key,'notifications-permission');});
testWidgets('Capture both filters and feed scroll',(tester)async{
final key=await mount(tester,NotificationsScreen(cubit:cubit));await entry.capture(tester,key,'notifications-all');expect(find.text('Today'),findsNWidgets(3));
await tester.ensureVisible(find.text('Security Alert'));await tester.pumpAndSettle();await entry.capture(tester,key,'notifications-all-lower');
await tester.tap(find.text('Unread'));await tester.pumpAndSettle();expect(find.byType(NotificationCard),findsNWidgets(3));await entry.capture(tester,key,'notifications-unread');
});
testWidgets('Unread tab count only counts loaded records despite larger server total',(tester)async{
when(()=>repo.list(page:any(named:'page'),pageSize:any(named:'pageSize'),filter:any(named:'filter'),q:any(named:'q'))).thenAnswer((call)async=>page([fixtures()[0]],total:42,pages:3));
final key=await mount(tester,NotificationsScreen(cubit:cubit),settle:false);expect(cubit.hasUnread.value,true);expect(find.text('1'),findsOneWidget);expect(find.text('42'),findsNothing);await tester.runAsync(()async{final b=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;final img=await b.toImage(pixelRatio:1);final bytes=await img.toByteData(format:ui.ImageByteFormat.png);File('${entry.output}/notifications-count-partial.png').writeAsBytesSync(bytes!.buffer.asUint8List());img.dispose();});expect(tester.takeException(),isNull);
});
testWidgets('Opening pending approval hides inline actions after return without decision',(tester)async{
await entry.setup(tester);final key=GlobalKey();var openCount=0;
final router=GoRouter(initialLocation:AppRoutes.notifications,routes:[GoRoute(path:AppRoutes.notifications,builder:(_,_)=>NotificationsScreen(cubit:cubit)),GoRoute(path:AppRoutes.approvalDetail,builder:(_,_) {openCount++;return const Scaffold(body:Text('Mock approval detail, no decision taken'));})]);addTearDown(router.dispose);
await tester.pumpWidget(RepaintBoundary(key:key,child:MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),routerConfig:router)));await tester.pumpAndSettle();expect(find.text('Approve'),findsOneWidget);
await tester.tap(find.text('Netflix Subscription'));await tester.pumpAndSettle();expect(openCount,1);router.pop();await tester.pumpAndSettle();expect(find.text('Approve'),findsNothing);expect(find.text('Decline'),findsNothing);expect((cubit.state as NotificationsLoaded).items.first.metadata?['live'],true);await entry.capture(tester,key,'notifications-pending-read-return');
});
testWidgets('Opening generic unread alert removes it immediately from unread',(tester)async{
final key=await mount(tester,NotificationsScreen(cubit:cubit));await tester.tap(find.text('Unread'));await tester.pumpAndSettle();await tester.tap(find.text('Purchase Completed'));await tester.pumpAndSettle();expect(find.text('Purchase Completed'),findsNothing);expect(find.text('2'),findsOneWidget);await entry.capture(tester,key,'notifications-unread-after-reading');
});
testWidgets('Empty feed capture',(tester)async{when(()=>repo.list(page:any(named:'page'),pageSize:any(named:'pageSize'),filter:any(named:'filter'),q:any(named:'q'))).thenAnswer((_)async=>page([]));final key=await mount(tester,NotificationsScreen(cubit:cubit));await entry.capture(tester,key,'notifications-empty');});
test('Figma event titles receive fallback assets for completion price and security',(){final f=fixtures();expect(notificationIconAsset(f[1]),'assets/icons/notification/chart.png');expect(notificationIconAsset(f[4]),'assets/icons/notification/bell.png');expect(notificationIconAsset(f[5]),'assets/icons/notification/bell.png');});
}
