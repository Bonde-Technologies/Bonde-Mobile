import 'dart:io';
import 'dart:ui' as ui;
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/core/widgets/bonde_button.dart';
import 'package:bonde/features/onboarding/presentation/onboarding_screen.dart';
import 'package:bonde/features/onboarding/presentation/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

const output='/home/pappy-coder/Projects/bonde/outputs/ui-audit/mobile/screens';
Future<void> setup(WidgetTester tester) async {
  tester.view.physicalSize=const Size(390,844);
  tester.view.devicePixelRatio=1;
  tester.view.padding=FakeViewPadding(top:47,bottom:34);
  addTearDown(tester.view.reset);
  final geist=FontLoader('Geist')..addFont(rootBundle.load('assets/fonts/Geist-Variable.ttf'));
  await geist.load();
  final icons=FontLoader('MaterialIcons')..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}
Future<void> capture(WidgetTester tester, GlobalKey key,String name) async {
  await tester.runAsync(() async {await Future<void>.delayed(const Duration(milliseconds:300));});
  await tester.pumpAndSettle();
  final boundary=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await tester.runAsync(() async {
    final image=await boundary.toImage(pixelRatio:1);
    final data=await image.toByteData(format:ui.ImageByteFormat.png);
    File('$output/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
    image.dispose();
  });
  for(final type in [Image,Text,BondeButton]){
    for(final element in find.byType(type).evaluate()){
      final widget=element.widget;
      if(widget is Text) print('AUDIT $name text=${widget.data} rect=${tester.getRect(find.byWidget(widget))}');
      if(widget is Image) print('AUDIT $name image=${tester.getRect(find.byWidget(widget))}');
      if(widget is BondeButton) print('AUDIT $name button=${tester.getRect(find.byWidget(widget))}');
    }
  }
  expect(tester.takeException(),isNull);
}
GoRouter makeRouter()=>GoRouter(initialLocation:AppRoutes.onboarding,routes:[
 GoRoute(path:AppRoutes.onboarding,builder:(_,__)=>const OnboardingScreen()),
 GoRoute(path:AppRoutes.login,builder:(_,__)=>const Scaffold(body:Text('LOGIN DESTINATION'))),
 GoRoute(path:AppRoutes.register,builder:(_,__)=>const Scaffold(body:Text('REGISTER DESTINATION'))),
]);
void main(){
 testWidgets('capture splash after entrance animation', (tester) async {
  await setup(tester); var finishes=0; final key=GlobalKey();
  await tester.pumpWidget(RepaintBoundary(key:key,child:MaterialApp(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),home:SplashScreen(onFinished:()=>finishes++))));
  await tester.pump(const Duration(milliseconds:2600));
  await capture(tester,key,'splash-dark'); expect(finishes,1);
 });
 testWidgets('capture three onboarding pages and verify Next, Back, swipe, final Sign Up', (tester) async {
  await setup(tester); final key=GlobalKey(); final router=makeRouter(); addTearDown(router.dispose);
  await tester.pumpWidget(RepaintBoundary(key:key,child:MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),routerConfig:router)));
  await capture(tester,key,'onboarding-01');
  await tester.tap(find.text('Next')); await tester.pumpAndSettle();
  await capture(tester,key,'onboarding-02');
  await tester.tap(find.byIcon(Icons.arrow_back_ios_new)); await tester.pumpAndSettle();
  expect(find.text('Your AI Wallet'),findsOneWidget);
  await tester.drag(find.byType(PageView),const Offset(-350,0)); await tester.pumpAndSettle();
  expect(find.text('Spend your way'),findsOneWidget);
  await tester.tap(find.text('Next')); await tester.pumpAndSettle();
  await capture(tester,key,'onboarding-03');
  await tester.tap(find.widgetWithText(BondeButton,'Sign Up')); await tester.pumpAndSettle();
  expect(find.text('REGISTER DESTINATION'),findsOneWidget);
 });
 for(var page=0;page<3;page++){
  testWidgets('Skip on onboarding page ${page+1} reaches login', (tester) async {
   await setup(tester); final router=makeRouter(); addTearDown(router.dispose);
   await tester.pumpWidget(MaterialApp.router(theme:BondeTheme.dark(),routerConfig:router)); await tester.pumpAndSettle();
   for(var index=0;index<page;index++){await tester.tap(find.text('Next'));await tester.pumpAndSettle();}
   await tester.tap(find.text('Skip')); await tester.pumpAndSettle();
   expect(find.text('LOGIN DESTINATION'),findsOneWidget);
  });
 }
 testWidgets('last onboarding page Login footer reaches login', (tester) async {
  await setup(tester); final router=makeRouter(); addTearDown(router.dispose);
  await tester.pumpWidget(MaterialApp.router(theme:BondeTheme.dark(),routerConfig:router));await tester.pumpAndSettle();
  for(var index=0;index<2;index++){await tester.tap(find.text('Next'));await tester.pumpAndSettle();}
  await tester.tap(find.text('Login'));await tester.pumpAndSettle();
  expect(find.text('LOGIN DESTINATION'),findsOneWidget);
 });
}
