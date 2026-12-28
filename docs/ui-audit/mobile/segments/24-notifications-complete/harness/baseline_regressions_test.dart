import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import '../../../../../../test/helpers/set_design_size.dart';
import 'before/lib/core/notifications/push_service.dart';
import 'before/lib/features/notifications/presentation/notification_permission_screen.dart';
import 'before/lib/features/notifications/data/notification_item.dart';
import 'before/lib/core/notifications/notification_models.dart';
class Push extends Mock implements PushService {}
void main(){
 test('baseline: opening read approval hides decisions',(){final i=NotificationItem(id:'n',title:'Request',content:'Review request',status:NotificationStatus.read,type:NotificationType.card,createdAt:DateTime(2026),metadata:{'live':true,'entityType':'finance_authorization','entityId':'request','action':'finance.authorization.request'});expect(i.isApprovalDecision,isFalse);});
 test('baseline: encoded separators survive route validation',(){expect(const NotificationDeepLink(entityType:'card',entityId:'a%2Fb').resolveRoute(),contains('a%2Fb'));});
 testWidgets('baseline: permission result replaces a covering route',(t)async{
 setDesignSize(t);final push=Push();final pending=Completer<bool>();when(push.requestPermission).thenAnswer((_)=>pending.future);GetIt.I.registerSingleton<PushService>(push);GetIt.I.registerSingleton<UiFeedbackService>(UiFeedbackService());addTearDown(GetIt.I.reset);
 final router=GoRouter(initialLocation:AppRoutes.notificationPermission,routes:[GoRoute(path:AppRoutes.notificationPermission,builder:(_,_)=>const NotificationPermissionScreen()),GoRoute(path:'/covered',builder:(_,_)=>const Scaffold(body:Text('Covered'))),GoRoute(path:AppRoutes.notifications,builder:(_,_)=>const Scaffold(body:Text('Feed')))]);addTearDown(router.dispose);
 await t.pumpWidget(MaterialApp.router(theme:BondeTheme.dark(),scaffoldMessengerKey:AppGlobals.scaffoldMessengerKey,routerConfig:router));await t.pumpAndSettle();await t.ensureVisible(find.text('Continue'));await t.pumpAndSettle();await t.tap(find.text('Continue'));await t.pump();unawaited(router.push('/covered'));await t.pumpAndSettle();pending.complete(false);await t.pumpAndSettle();expect(router.state.uri.path,AppRoutes.notifications);expect(find.text('Covered'),findsNothing);
 });
}
