import 'package:bonde/core/widgets/bonde_notification_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/asset_mock.dart';
import '../../helpers/set_design_size.dart';

void main() {
  Widget wrap({
    String? title,
    String? body,
    String timeAgo = 'Just now',
    VoidCallback? onTap,
  }) => MaterialApp(
    home: Scaffold(
      body: Center(
        child: BondeNotificationBanner(
          title: title,
          body: body,
          timeAgo: timeAgo,
          onTap: onTap,
        ),
      ),
    ),
  );

  Finder favicon() =>
      find.byWidgetPredicate((w) => w is Image && w.image is AssetImage);

  testWidgets('renders title, body, app icon and timestamp', (tester) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    await tester.pumpWidget(
      wrap(
        title: 'Purchase approved',
        body: 'You spent \$12.50 at Blue Bottle Coffee.',
        timeAgo: '34m ago',
      ),
    );

    expect(find.text('Purchase approved'), findsOneWidget);
    expect(
      find.text('You spent \$12.50 at Blue Bottle Coffee.'),
      findsOneWidget,
    );
    expect(find.text('34m ago'), findsOneWidget);
    expect(favicon(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('defaults the timestamp to Just now', (tester) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    await tester.pumpWidget(wrap(title: 'Hi', body: 'There'));

    expect(find.text('Just now'), findsOneWidget);
  });

  testWidgets('renders body-only when the title is absent', (tester) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    await tester.pumpWidget(wrap(body: 'A body with no title'));

    expect(find.text('A body with no title'), findsOneWidget);
    expect(find.text('Just now'), findsOneWidget);
  });

  testWidgets('invokes onTap when the banner is tapped', (tester) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    var tapped = false;
    await tester.pumpWidget(wrap(title: 'Tap me', onTap: () => tapped = true));

    await tester.tap(find.byType(BondeNotificationBanner));
    await tester.pump();

    expect(tapped, isTrue);
  });

  testWidgets('renders nothing when title and body are both absent', (
    tester,
  ) async {
    setDesignSize(tester);
    mockImageAssets(tester);
    await tester.pumpWidget(wrap());

    expect(favicon(), findsNothing);
    expect(find.text('Just now'), findsNothing);
  });
}
