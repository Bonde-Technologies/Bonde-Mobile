import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'passcode_entry_fakes.dart';

Widget ownedFinance(Widget child, {String id = 'test'}) {
  final session = EntrySession(unlocked: true, id: id);
  addTearDown(session.close);
  return BlocProvider<SessionCubit>.value(value: session.cubit, child: child);
}
