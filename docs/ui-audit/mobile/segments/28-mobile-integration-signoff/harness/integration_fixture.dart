// Synthetic fixtures only. Every network operation is intercepted here.
import 'dart:async';
import 'package:bonde/core/config/app_config.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/dio_provider.dart';
import 'package:bonde/core/storage/token_storage.dart';
import 'package:bonde/core/storage/offline_cache.dart';
import 'package:bonde/core/notifications/push_service.dart';
import 'package:bonde/core/notifications/notification_models.dart';
import 'package:bonde/core/services/biometric_service.dart';
import 'package:dio/dio.dart';

const fixtureConfig=AppConfig(apiBaseUrl:'https://integration.invalid/api',supabaseUrl:'',socketUrl:'',flavor:AppFlavor.dev,appName:'Bonde');
class FixtureTokens implements TokenStorage {
  FixtureTokens({this.stored=false}); bool stored;
  @override Future<String?> readAccessToken()async=>stored?'fixture-access':null;
  @override Future<String?> readRefreshToken()async=>stored?'fixture-refresh':null;
  @override Future<DateTime?> readExpiry()async=>stored?DateTime(2030):null;
  @override Future<void> clearAll()async{stored=false;}
  @override Future<void> saveTokens({required String accessToken,required String refreshToken,required DateTime expiry})async{stored=true;}
}
class FixtureBio implements BiometricService {
 @override Future<bool> isBiometricAvailable()async=>false;
 @override Future<bool> authenticate({required String reason})async=>false;
 @override Future<bool> isBiometricEnabled()async=>false;
 @override Future<void> setBiometricEnabled(bool enabled)async{}
}
class FixturePush implements PushService {
 final opened=StreamController<NotificationDeepLink>.broadcast();
 @override Stream<NotificationDeepLink> get onNotificationOpened=>opened.stream;
 @override Stream<NotificationMessage> get onForegroundMessage=>const Stream.empty();
 @override Stream<String> get onTokenRefresh=>const Stream.empty();
 @override Future<void> initialize()async{}
 @override Future<bool> checkPermission()async=>false;
 @override Future<bool> requestPermission()async=>false;
 @override Future<String?> getToken()async=>null;
 @override Future<void> showLocalNotification(NotificationMessage message)async{}
 @override Future<void> dispose()=>opened.close();
}
class FixtureApi extends ApiClient {
 FixtureApi():super(DioProvider(config:fixtureConfig,tokenStorage:FixtureTokens()));
 String account='fixture-owner';
 final writes=<String>[];
 final walletReads=<String>[];
 Map<String,dynamic> get profile=>{'id':account,'fullName':'Example Owner','email':'owner@example.test','phone':'+2348000000000','emailVerified':true,'phoneVerified':true,'identityVerified':true};
 Map<String,dynamic> get transaction=>{'id':'example-transaction','type':'PAYMENT','status':'SUCCESS','approvalStatus':'APPROVED','amount':'125.00','currency':'NGN','createdAt':'2026-12-27T10:00:00Z','description':'Example purchase','metadata':<String,dynamic>{}};
 @override Future<Response<T>> get<T>(String path,{Map<String,dynamic>? queryParameters,CancelToken? cancelToken})async{
  if(path=='/wallet')walletReads.add(account);
  final emptyPage={'items':<dynamic>[],'total':0,'page':1,'pageSize':20,'totalPages':0};
  final Object value=switch(path){
   '/profile'=>profile,'/auth/me'=>{'id':account,'email':'owner@example.test','role':'USER'},'/passcode'=>{'hasPasscode':true},
   '/profile/preferences'=>{'theme':'dark','autoLockSeconds':60,'language':'en','region':'NG','timeZone':'device'},
   '/wallet'=>{'id':'example-wallet','balance':account=='fixture-owner'?'11200.00':'22200.00','currency':'NGN'},
   '/wallet/budget'=>{'currency':'NGN','monthlyBudget':'20000.00','spent':'125.00','cardLimit':'10000.00','cardSpent':'125.00','resetAt':'2027-01-01T00:00:00Z','daysRemaining':4,'allocations':<dynamic>[]},
   '/finance/overview'=>{'userId':account,'capabilities':{'bankingConfigured':true,'bankingProvider':'flutterwave'},'customer':{'bankStatus':'READY'}},
   '/transactions/recent'=>[transaction],'/transactions'=>{...emptyPage,'items':[for(var i=0;i<8;i++){...transaction,'id':i==0?'example-transaction':'example-$i','description':i==0?'Example purchase':'Example purchase ${i+1}'}],'total':8},
   '/transactions/example-transaction'=>transaction,
   '/cards'=>emptyPage,'/notifications'=>emptyPage,'/notifications/unread-count'=>{'count':0},
   '/billing/summary'=>{'plan':'FREE','welcomeAllowance':10,'credits':{'total':10}},
   '/chats'=>emptyPage,'/auth/sessions'=>{'sessions':<dynamic>[]},'/profile/support'=><dynamic>[],
   _=><String,dynamic>{},
  };
  return Response<T>(requestOptions:RequestOptions(path:path),data:value as T);
 }
 @override Future<Response<T>> post<T>(String path,{Object? data,Map<String,dynamic>? queryParameters,CancelToken? cancelToken,bool showProcessing=true})async{
  writes.add(path);
  if(path=='/passcode/validate' && data is Map && data['passcode']=='1234')return Response<T>(requestOptions:RequestOptions(path:path),data:{'valid':true} as T);
  throw const ApiFailure(kind:FailureKind.business,message:'Synthetic integration fixture: this action is unavailable.');
 }
}

class FixtureCache implements OfflineCache {
 final values=<String,Object?>{};
 @override Future<void> init()async{}
 @override Future<T?> read<T>(String key)async=>values[key] as T?;
 @override Future<void> write<T>(String key,T value)async{values[key]=value;}
 @override Future<void> delete(String key)async{values.remove(key);}
 @override Future<void> clear()async{values.clear();}
}
