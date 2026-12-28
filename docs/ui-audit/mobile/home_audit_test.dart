import 'entry_audit_test.dart' as entry;
import 'package:bonde/core/widgets/bonde_bottom_nav_bar.dart';
import 'dart:async';

import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/config/app_globals.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/models/session_state.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/dio_provider.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/notifications/push_service.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:bonde/core/services/ui_feedback_service.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/utils/responsive.dart';
import 'package:bonde/core/widgets/bonde_transaction_card.dart';
import 'package:bonde/core/widgets/bonde_transaction_tile.dart';
import 'package:bonde/core/widgets/skeleton.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/home/data/home_models.dart';
import 'package:bonde/features/home/data/home_repository.dart';
import 'package:bonde/features/home/presentation/home_cubit.dart';
import 'package:bonde/features/home/presentation/home_screen.dart';
import 'package:bonde/features/home/presentation/widgets/home_quick_actions.dart';
import 'package:bonde/features/home/presentation/widgets/home_verify_banner.dart';
import 'package:bonde/features/home/presentation/widgets/kyc_banner.dart';
import 'package:bonde/features/home/presentation/widgets/phone_verification_banner.dart';
import 'package:bonde/features/notifications/data/notification_item.dart';
import 'package:bonde/features/notifications/data/notifications_repository.dart';
import 'package:bonde/features/notifications/notification_cubit.dart';
import 'package:bonde/features/notifications/presentation/notification_permission_screen.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';


import '/home/pappy-coder/Projects/bonde/Bonde-Mobile/test/helpers/fake_push_service.dart';

final GetIt getIt = GetIt.instance;

const AppConfig _kConfig = AppConfig(
  apiBaseUrl: 'http://localhost:3001/api',
  supabaseUrl: '',
  socketUrl: '',
  flavor: AppFlavor.dev,
  appName: 'Bonde',
);

class _MockHomeRepository extends Mock implements HomeRepository {}

class _MockNotificationsRepository extends Mock
    implements NotificationsRepository {}

class _MockLoggingService extends Mock implements LoggingService {}

class _MockSessionCubit extends Mock implements SessionCubit {}

class _NullTokenStorage implements TokenStorage {
  @override
  Future<void> clearAll() async {}

  @override
  Future<DateTime?> readExpiry() async => null;

  @override
  Future<String?> readRefreshToken() async => null;

  @override
  Future<String?> readAccessToken() async => null;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
    required DateTime expiry,
  }) async {}
}

/// Records verification resends so the rate-limit-sensitive flow can be
/// asserted without a network.
class _RecordingApiClient extends ApiClient {
  _RecordingApiClient()
    : super(DioProvider(config: _kConfig, tokenStorage: _NullTokenStorage()));

  final List<String> postedPaths = <String>[];
  final List<Map<String, dynamic>> postedBodies = <Map<String, dynamic>>[];
  ApiFailure? nextError;

  @override
  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    CancelToken? cancelToken,
    bool showProcessing = true,
  }) async {
    postedPaths.add(path);
    if (data is Map<String, dynamic>) postedBodies.add(data);
    final error = nextError;
    if (error != null) throw error;
    return Response<T>(
      requestOptions: RequestOptions(path: path),
      statusCode: 200,
      data: <String, dynamic>{'status': 'sent'} as T,
    );
  }
}

const UserProfile _verified = UserProfile(
  fullName: 'Ada Lovelace',
  email: 'ada@example.com',
  emailVerified: true,
  phoneVerified: true,
  identityVerified: true,
);

const UserProfile _unverified = UserProfile(
  fullName: 'Ada Lovelace',
  email: 'ada@example.com',
  emailVerified: false,
  phoneVerified: true,
  identityVerified: true,
);

/// Email is fine; only the phone is outstanding. This is the state a returning
/// user lands in after logging in with an unverified number.
const UserProfile _phoneUnverified = UserProfile(
  fullName: 'Ada Lovelace',
  email: 'ada@example.com',
  emailVerified: true,
  phoneVerified: false,
  identityVerified: true,
);

/// Email + phone are done; only identity verification is outstanding.
const UserProfile _identityUnverified = UserProfile(
  fullName: 'Ada Lovelace',
  email: 'ada@example.com',
  emailVerified: true,
  phoneVerified: true,
  identityVerified: false,
);

const WalletBalance _balance = WalletBalance(
  balance: '125000.50',
  currency: 'NGN',
);

HomeTransaction _txn({
  String id = 'txn_1',
  HomeTransactionType type = HomeTransactionType.deposit,
  HomeTransactionStatus status = HomeTransactionStatus.success,
  HomeApprovalStatus approvalStatus = HomeApprovalStatus.approved,
  String? description,
  String amount = '5000.00',
}) => HomeTransaction(
  id: id,
  type: type,
  status: status,
  approvalStatus: approvalStatus,
  amount: amount,
  currency: 'NGN',
  createdAt: DateTime.utc(2026, 1, 5, 10),
  description: description,
);


void main(){
 late _MockHomeRepository repository; late HomeCubit cubit; late _MockLoggingService log;
 setUp((){
 repository=_MockHomeRepository();log=_MockLoggingService();
 when(()=>log.error(any(),any(),any())).thenReturn(null);
 when(repository.wallet).thenAnswer((_)async=>const WalletBalance(balance:'24589.50',currency:'NGN'));
 when(repository.profile).thenAnswer((_)async=>const UserProfile(fullName:'Techyabbey',email:'fixture@example.test',emailVerified:true,phoneVerified:true,identityVerified:true));
 when(repository.recentTransactions).thenAnswer((_)async=>[_txn(description:'Netflix.com',amount:'500.00')]);
 when(repository.cardSpend).thenAnswer((_)async=>const CardSpend(spent:'6400.00',limit:'10000.00'));
 cubit=HomeCubit(repository,log);
 getIt.registerSingleton<PushService>(FakePushService());
 addTearDown(()async {await cubit.close();await getIt.reset();});
 });
 Future<void> mount(WidgetTester tester,GlobalKey key)async{
 await entry.setup(tester);
 final router=GoRouter(initialLocation:AppRoutes.home,routes:[
 GoRoute(path:AppRoutes.home,builder:(_,_)=>Scaffold(body:HomeScreen(cubit:cubit),bottomNavigationBar:BondeBottomNavBar(currentIndex:0,onDestinationSelected:(i){},onActionTap:(){}))),
 for(final pair in [(AppRoutes.fundWallet,'Fund destination'),(AppRoutes.createCard,'Card destination'),(AppRoutes.approvals,'Approval destination'),(AppRoutes.transactions,'Activity destination'),(AppRoutes.profile,'Profile destination'),(AppRoutes.notifications,'Notifications destination'),(AppRoutes.phoneVerification,'Phone destination'),(AppRoutes.kycVerification,'KYC destination')])
 GoRoute(path:pair.$1,builder:(_,_)=>Scaffold(body:Text(pair.$2))),
 GoRoute(path:AppRoutes.transactionDetail,builder:(_,_)=>const Scaffold(body:Text('Transaction destination'))),
 ]);
 addTearDown(router.dispose);
 await tester.pumpWidget(RepaintBoundary(key:key,child:MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),routerConfig:router)));
 await tester.pumpAndSettle();
 }
 testWidgets('Home populated, hidden balance and recent list captures',(tester)async{
 final key=GlobalKey();await mount(tester,key);
 await entry.capture(tester,key,'home-filled-visible');
 await tester.tap(find.byTooltip('Hide balance'));await tester.pumpAndSettle();
 expect(find.byTooltip('Show balance'),findsOneWidget);
 await entry.capture(tester,key,'home-filled-hidden');
 await tester.ensureVisible(find.text('Recent transaction'));await tester.pumpAndSettle();
 await entry.capture(tester,key,'home-filled-recent');
 });
 testWidgets('Home empty with KYC reminder captures',(tester)async{
 when(repository.wallet).thenAnswer((_)async=>WalletBalance.zero);
 when(repository.profile).thenAnswer((_)async=>_identityUnverified);
 when(repository.recentTransactions).thenAnswer((_)async=>[]);
 when(repository.cardSpend).thenAnswer((_)async=>CardSpend.none);
 final key=GlobalKey();await mount(tester,key);
 await entry.capture(tester,key,'home-empty-kyc');
 await tester.ensureVisible(find.text('No transactions yet'));await tester.pumpAndSettle();
 await entry.capture(tester,key,'home-empty-recent');
 });
 testWidgets('Home multiple verification reminders can be swiped',(tester)async{
 when(repository.profile).thenAnswer((_)async=>const UserProfile(fullName:'Ada',email:'fixture@example.test',emailVerified:true,phoneVerified:false,identityVerified:false));
 final key=GlobalKey();await mount(tester,key);
 await entry.capture(tester,key,'home-reminders-phone');
 await tester.drag(find.byType(PageView),const Offset(-340,0));await tester.pumpAndSettle();
 await entry.capture(tester,key,'home-reminders-kyc');
 expect(find.text('Verify your identity').hitTestable(),findsOneWidget);
 });
 for(final pair in [('Fund Wallet','Fund destination'),('Create Card','Card destination'),('Approvals','Approval destination'),('Activity','Activity destination')]){
 testWidgets('Home quick action ${pair.$1} reaches route fixture',(tester)async{
 final key=GlobalKey();await mount(tester,key);await tester.tap(find.text(pair.$1));await tester.pumpAndSettle();expect(find.text(pair.$2),findsOneWidget);
 });
 }
}
