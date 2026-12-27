import 'dart:async';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/services/profile_preferences.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../../../test/features/profile/avatar_handoff_test.dart' as f;
import '../../../../../../test/helpers/avatar_fixture.dart';
import '../../../../../../test/helpers/passcode_entry_fakes.dart';
import '../../../../../../test/helpers/set_design_size.dart';
import 'before/lib/features/profile/presentation/profile_screen.dart';

class Picker extends ImagePickerPlatform {
  Picker(this.result);
  final Future<XFile?> result;
  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) => result;
}

void main() {
  for (final mode in ['touch', 'immediate', 'native-pause']) {
    testWidgets('baseline confirms $mode gap', (t) async {
      SharedPreferences.setMockInitialValues({});
      await ProfilePreferences.instance.bind(null);
      await ProfilePreferences.instance.bind('owner');
      final session = EntrySession(unlocked: true, id: 'owner');
      final api = f.AvatarApi();
      getIt.registerSingleton<ApiClient>(api);
      final picker = Completer<XFile?>();
      final previous = ImagePickerPlatform.instance;
      ImagePickerPlatform.instance = Picker(picker.future);
      int signs = 0;
      when(() => api.get<dynamic>(any())).thenAnswer(
        (i) async => f.avatarResponse(
          i.positionalArguments.first == '/profile'
              ? {
                  'id': 'owner',
                  'fullName': 'Example Owner',
                  'email': 'owner@example.test',
                }
              : {},
        ),
      );
      when(() => api.post<dynamic>(any(), data: any(named: 'data'))).thenAnswer(
        (_) async {
          signs++;
          throw const FormatException('Synthetic stop before upload');
        },
      );
      addTearDown(() async {
        ImagePickerPlatform.instance = previous;
        await t.pumpWidget(const SizedBox());
        await t.pump();
        await session.close();
        await getIt.reset();
        await ProfilePreferences.instance.bind(null);
      });
      setDesignSize(t);
      await t.pumpWidget(
        MaterialApp(
          theme: BondeTheme.dark(),
          builder: (_, child) => BlocProvider<SessionCubit>.value(
            value: session.cubit,
            child: child!,
          ),
          home: const ProfileScreen(edit: true),
        ),
      );
      await t.pumpAndSettle();
      final edit = find.descendant(
        of: find.byTooltip('Change profile photo'),
        matching: find.byType(InkWell),
      );
      if (mode == 'touch') {
        expect(t.getSize(edit).shortestSide, lessThan(48));
        expect(find.text('Save photo'), findsNothing);
        return;
      }
      await t.tap(edit);
      await t.pump();
      if (mode == 'native-pause') {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      }
      picker.complete((await t.runAsync(avatarFixture))!);
      await flushAvatar(t);
      expect(signs, mode == 'immediate' ? 1 : 0);
      expect(find.text('Preview your profile photo'), findsNothing);
      expect(find.text('Save photo'), findsNothing);
    });
  }
}
