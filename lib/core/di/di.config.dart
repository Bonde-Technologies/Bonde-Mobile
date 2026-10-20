// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:flutter_secure_storage/flutter_secure_storage.dart' as _i558;
import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;

import '../../features/approvals/approval_center_cubit.dart' as _i474;
import '../../features/approvals/data/approvals_repository.dart' as _i268;
import '../../features/cards/cards_list_cubit.dart' as _i932;
import '../../features/cards/data/cards_repository.dart' as _i469;
import '../../features/home/data/home_cache.dart' as _i839;
import '../../features/home/data/home_repository.dart' as _i65;
import '../../features/home/presentation/home_cubit.dart' as _i982;
import '../../features/kyc/data/kyc_repository.dart' as _i780;
import '../../features/notifications/data/notifications_repository.dart'
    as _i50;
import '../../features/notifications/notification_cubit.dart' as _i175;
import '../../features/passcode/data/passcode_repository.dart' as _i637;
import '../bloc/bonde_bloc_observer.dart' as _i539;
import '../config/app_config.dart' as _i650;
import '../network/api_client.dart' as _i557;
import '../network/dio_provider.dart' as _i651;
import '../notifications/push_service.dart' as _i593;
import '../notifications/push_session_sync.dart' as _i1050;
import '../services/biometric_service.dart' as _i374;
import '../services/connectivity_cubit.dart' as _i429;
import '../services/connectivity_service.dart' as _i47;
import '../services/logging_service.dart' as _i520;
import '../services/socket_service.dart' as _i411;
import '../services/ui_feedback_service.dart' as _i31;
import '../storage/offline_cache.dart' as _i153;
import '../storage/prefs_storage.dart' as _i223;
import '../storage/storage_module.dart' as _i699;
import '../storage/token_storage.dart' as _i973;
import '../theme/theme_cubit.dart' as _i611;

// initializes the registration of main-scope dependencies inside of GetIt
_i174.GetIt $initGetIt(
  _i174.GetIt getIt, {
  String? environment,
  _i526.EnvironmentFilter? environmentFilter,
}) {
  final gh = _i526.GetItHelper(getIt, environment, environmentFilter);
  final appConfigModule = _$AppConfigModule();
  final storageModule = _$StorageModule();
  gh.factory<_i611.ThemeCubit>(() => _i611.ThemeCubit());
  gh.lazySingleton<_i650.AppConfig>(() => appConfigModule.appConfig);
  gh.lazySingleton<_i47.ConnectivityService>(() => _i47.ConnectivityService());
  gh.lazySingleton<_i520.LoggingService>(() => _i520.LoggingService());
  gh.lazySingleton<_i31.UiFeedbackService>(() => _i31.UiFeedbackService());
  gh.lazySingleton<_i558.FlutterSecureStorage>(
    () => storageModule.secureStorage,
  );
  gh.lazySingleton<_i411.SocketService>(() => _i411.WebSocketService());
  gh.factory<_i539.BondeBlocObserver>(
    () => _i539.BondeBlocObserver(gh<_i520.LoggingService>()),
  );
  gh.factory<_i429.ConnectivityCubit>(
    () => _i429.ConnectivityCubit(gh<_i47.ConnectivityService>()),
  );
  gh.lazySingleton<_i153.OfflineCache>(() => _i153.HiveOfflineCache());
  gh.lazySingleton<_i374.BiometricService>(
    () => _i374.LocalAuthBiometricService(gh<_i558.FlutterSecureStorage>()),
  );
  gh.lazySingleton<_i973.TokenStorage>(
    () => _i973.SecureTokenStorage(gh<_i558.FlutterSecureStorage>()),
  );
  gh.lazySingleton<_i593.PushService>(
    () => _i593.FirebasePushService(gh<_i520.LoggingService>()),
  );
  gh.lazySingleton<_i223.PrefsStorage>(() => _i223.SharedPrefsStorage());
  gh.lazySingleton<_i651.DioProvider>(
    () => _i651.DioProvider(
      config: gh<_i650.AppConfig>(),
      tokenStorage: gh<_i973.TokenStorage>(),
    ),
  );
  gh.lazySingleton<_i557.ApiClient>(
    () => _i557.ApiClient(gh<_i651.DioProvider>()),
  );
  gh.lazySingleton<_i839.HomeCache>(
    () => _i839.HomeCache(gh<_i153.OfflineCache>()),
  );
  gh.lazySingleton<_i268.ApprovalsRepository>(
    () => _i268.ApprovalsRepository(gh<_i557.ApiClient>()),
  );
  gh.lazySingleton<_i469.CardsRepository>(
    () => _i469.CardsRepository(gh<_i557.ApiClient>()),
  );
  gh.lazySingleton<_i65.HomeRepository>(
    () => _i65.HomeRepository(gh<_i557.ApiClient>()),
  );
  gh.lazySingleton<_i780.KycRepository>(
    () => _i780.KycRepository(gh<_i557.ApiClient>()),
  );
  gh.lazySingleton<_i50.NotificationsRepository>(
    () => _i50.NotificationsRepository(gh<_i557.ApiClient>()),
  );
  gh.lazySingleton<_i637.PasscodeRepository>(
    () => _i637.PasscodeRepository(gh<_i557.ApiClient>()),
  );
  gh.lazySingleton<_i982.HomeCubit>(
    () => _i982.HomeCubit(
      gh<_i65.HomeRepository>(),
      gh<_i520.LoggingService>(),
      cache: gh<_i839.HomeCache>(),
    ),
  );
  gh.lazySingleton<_i932.CardsListCubit>(
    () => _i932.CardsListCubit(
      gh<_i469.CardsRepository>(),
      gh<_i520.LoggingService>(),
    ),
  );
  gh.lazySingleton<_i1050.PushSessionSync>(
    () => _i1050.PushSessionSync(
      gh<_i593.PushService>(),
      gh<_i50.NotificationsRepository>(),
      gh<_i520.LoggingService>(),
    ),
  );
  gh.lazySingleton<_i175.NotificationCubit>(
    () => _i175.NotificationCubit(
      gh<_i50.NotificationsRepository>(),
      gh<_i520.LoggingService>(),
    ),
  );
  gh.lazySingleton<_i474.ApprovalCenterCubit>(
    () => _i474.ApprovalCenterCubit(
      gh<_i268.ApprovalsRepository>(),
      gh<_i520.LoggingService>(),
    ),
  );
  return getIt;
}

class _$AppConfigModule extends _i650.AppConfigModule {}

class _$StorageModule extends _i699.StorageModule {}
