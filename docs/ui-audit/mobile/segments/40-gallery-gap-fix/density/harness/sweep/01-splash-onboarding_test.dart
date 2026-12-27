import '../../../../39-consolidated-final-mobile-fix/harness/sweep/capture_fonts.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:bonde/core/router/app_routes.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/onboarding/presentation/onboarding_screen.dart';
import 'package:bonde/features/onboarding/presentation/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import '../../../../../entry_audit_test.dart' as fonts;
import '../../../../01-splash-onboarding/harness/onboarding_before.dart' as before;
import '../../../../01-splash-onboarding/harness/splash_before.dart' as beforeSplash;
const output='/home/pappy-coder/Projects/bonde/Bonde-Mobile/docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/01-splash-onboarding';
Future<void> snap(WidgetTester t,GlobalKey key,String path)async{
 await t.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:100));});await t.pumpAndSettle();
 final boundary=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
 await t.runAsync(()async{final img=await boundary.toImage(pixelRatio:1);final data=await img.toByteData(format:ui.ImageByteFormat.png);File('$output/$path.png').writeAsBytesSync(data!.buffer.asUint8List());img.dispose();});
 expect(t.takeException(),isNull);
}
void main(){ setUpAll(loadFallbackFont);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/01-splash-onboarding/after').createSync(recursive:true);Directory('docs/ui-audit/mobile/segments/40-gallery-gap-fix/density/sweep/${const String.fromEnvironment('SWEEP_PHASE',defaultValue:'before')}/01-splash-onboarding/before').createSync(recursive:true);
 final sizes=[
  ('320x568',const Size(320,568),20.0,0.0,1.0),
  ('360x640-text150',const Size(360,640),24.0,24.0,1.5),
  ('390x844',const Size(390,844),47.0,34.0,1.0),
  ('414x896',const Size(414,896),44.0,34.0,1.0),
  ('430x932-text200',const Size(430,932),59.0,34.0,2.0),
  ('568x320-landscape',const Size(568,320),0.0,24.0,1.0),
  ('600x960-foldable',const Size(600,960),24.0,24.0,1.5),
  ('320x568-text200',const Size(320,568),20.0,0.0,2.0),
  ('844x390-notched',const Size(844,390),0.0,21.0,1.0),
 ];
 for(final size in sizes){for(final version in ['after']){
 testWidgets('$version onboarding ${size.$1}',(t)async{
  await fonts.setup(t);t.view.physicalSize=size.$2;t.view.padding=FakeViewPadding(top:size.$3,bottom:size.$4,left:size.$1.endsWith('notched')?44:0,right:size.$1.endsWith('notched')?44:0);
  final k=GlobalKey();final router=GoRouter(initialLocation:'/',routes:[GoRoute(path:'/',builder:(_,__)=>version=='before'?const before.OnboardingScreen():const OnboardingScreen()),GoRoute(path:AppRoutes.login,builder:(_,__)=>const Scaffold(body:Text('LOGIN'))),GoRoute(path:AppRoutes.register,builder:(_,__)=>const Scaffold(body:Text('REGISTER')))]);addTearDown(router.dispose);
  await t.pumpWidget(RepaintBoundary(key:k,child:MaterialApp.router(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),routerConfig:router,builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(textScaler:TextScaler.linear(size.$5)),child:child!))));await t.pumpAndSettle();
  for(var page=1;page<=3;page++){
   t.widget<PageView>(find.byType(PageView)).controller!.jumpToPage(page-1);await t.pumpAndSettle();
   expect(find.text(['Your AI Wallet','Spend your way',"You're In Control"][page-1]),findsOneWidget);
   // Older layout overflows are evidence, not failures of the after layout.
   if(version=='before'){while(t.takeException()!=null){}}
   final stem='$version/onboarding-0$page-${size.$1}';
   if(version=='after'){await snap(t,k,stem);}else{
    final b=k.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await t.runAsync(()async{final img=await b.toImage(pixelRatio:1);final bytes=await img.toByteData(format:ui.ImageByteFormat.png);File('$output/$stem.png').writeAsBytesSync(bytes!.buffer.asUint8List());img.dispose();});
   }
   if(version=='after'&&size.$5>1){final action=find.widgetWithText(FilledButton,page==3?'Sign UP':'Next');await t.ensureVisible(action);await snap(t,k,'$stem-action');}

  }
 });
 testWidgets('$version splash ${size.$1}',(t)async{
  await fonts.setup(t);t.view.physicalSize=size.$2;t.view.padding=FakeViewPadding(top:size.$3,bottom:size.$4,left:size.$1.endsWith('notched')?44:0,right:size.$1.endsWith('notched')?44:0);final k=GlobalKey();
  await t.pumpWidget(RepaintBoundary(key:k,child:MaterialApp(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),builder:(context,child)=>MediaQuery(data:MediaQuery.of(context).copyWith(textScaler:TextScaler.linear(size.$5)),child:child!),home:version=='before'?const beforeSplash.SplashScreen():const SplashScreen())));await t.pump(const Duration(milliseconds:2600));await snap(t,k,'$version/splash-${size.$1}');
 });
 }}
}
