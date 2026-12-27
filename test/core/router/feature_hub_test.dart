import 'package:bonde/core/router/app_router.dart';
import 'package:bonde/core/router/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import '../../helpers/finance_owner_fixture.dart';

void main() {
  testWidgets(
    'central quick actions open a registered destination and close the sheet',
    (tester) async {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
              body: TextButton(
                onPressed: () => showFeatureHub(context),
                child: const Text('Open actions'),
              ),
            ),
          ),
          GoRoute(
            path: AppRoutes.profile,
            builder: (_, _) =>
                const Scaffold(body: Text('Profile destination')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ownedFinance(MaterialApp.router(routerConfig: router)),
      );
      await tester.tap(find.text('Open actions'));
      await tester.pumpAndSettle();
      expect(find.text('Quick actions'), findsOneWidget);
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Profile destination'), findsOneWidget);
      expect(find.text('Quick actions'), findsNothing);
    },
  );
}
