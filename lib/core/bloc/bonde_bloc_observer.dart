import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

import '../services/logging_service.dart';

/// Global Bloc lifecycle observer.
///
/// Logs every state transition and exceptions through [LoggingService], so no
/// feature bloc needs its own logging. Attached once in `main()` via
/// `Bloc.observer`.
@injectable
class BondeBlocObserver extends BlocObserver {
  BondeBlocObserver(this._log);

  final LoggingService _log;

  @override
  void onCreate(BlocBase<dynamic> bloc) {
    super.onCreate(bloc);
    _log.debug('[bloc] created ${bloc.runtimeType}');
  }

  @override
  void onChange(BlocBase<dynamic> bloc, Change<dynamic> change) {
    super.onChange(bloc, change);
    _log.debug(
      '[bloc] ${bloc.runtimeType} '
      '${change.currentState.runtimeType} → ${change.nextState.runtimeType}',
    );
  }

  @override
  void onTransition(
    Bloc<dynamic, dynamic> bloc,
    Transition<dynamic, dynamic> transition,
  ) {
    super.onTransition(bloc, transition);
    _log.debug(
      '[bloc] ${bloc.runtimeType} '
      '${transition.event.runtimeType} -> ${transition.nextState.runtimeType}',
    );
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    super.onError(bloc, error, stackTrace);
    _log.error('[bloc] ${bloc.runtimeType} error', error, stackTrace);
  }
}
