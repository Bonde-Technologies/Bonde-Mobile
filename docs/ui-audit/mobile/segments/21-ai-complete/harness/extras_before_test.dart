import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:record/record.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'before/lib/features/chats/presentation/merchant_browser_screen.dart';
import 'before/lib/features/chats/presentation/voice_recording_dialog.dart';
import '../../../../../../test/helpers/passcode_entry_fakes.dart';
import 'capture_before_test.dart' as matrix;
class Recorder extends Mock implements AudioRecorder {}
Future<void> snap(WidgetTester t,GlobalKey key,String name)async {
 await t.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:40));});await t.pump();
 await t.runAsync(()async{final b=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;final im=await b.toImage(pixelRatio:1);final bytes=await im.toByteData(format:ui.ImageByteFormat.png);File('docs/ui-audit/mobile/segments/21-ai-complete/before/${t.view.physicalSize.width.toInt()}x${t.view.physicalSize.height.toInt()}-${t.platformDispatcher.textScaleFactor.toStringAsFixed(1)}-k${t.view.viewInsets.bottom.toInt()}-$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());im.dispose();});
 expect(t.takeException(),isNull);
}
void main(){for(final cfg in matrix.configs){
 testWidgets('${cfg.name} merchant unavailable and voice permission states',(t)async{
 final handler=FlutterError.onError;FlutterError.onError=(d){if(d.exceptionAsString().contains('overflowed')){File('docs/ui-audit/mobile/segments/21-ai-complete/before/render-notes.log').writeAsStringSync('${cfg.name}: ${d.exceptionAsString()}\n',mode:FileMode.append);}else{handler?.call(d);}};addTearDown(()=>FlutterError.onError=handler);
 await matrix.setupCapture(t,cfg);final key=GlobalKey();final session=EntrySession(unlocked:true),rec=Recorder();addTearDown(session.close);
 when(rec.hasPermission).thenAnswer((_)async=>false);when(rec.dispose).thenAnswer((_)async{});when(rec.cancel).thenAnswer((_)async{});
 Widget app(Widget child)=>RepaintBoundary(key:key,child:MaterialApp(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),builder:(_,c)=>BlocProvider<SessionCubit>.value(value:session.cubit,child:c!),home:child));
 await t.pumpWidget(app(const MerchantBrowserScreen(url:'unsupported:fixture',merchant:'Merchant')));await t.pumpAndSettle();await snap(t,key,'ai-merchant-unavailable');
 await t.pumpWidget(app(Scaffold(body:Builder(builder:(context)=>Center(child:FilledButton(onPressed:()=>showDialog<void>(context:context,builder:(_)=>VoiceRecordingDialog(recorder:rec)),child:const Text('Voice input')))))));await t.pumpAndSettle();
 await t.tap(find.text('Voice input'));await t.pumpAndSettle();await snap(t,key,'ai-voice-ready');
 await t.ensureVisible(find.text('Start recording'));await t.tap(find.text('Start recording'));await t.pumpAndSettle();await snap(t,key,'ai-voice-permission-denied');
 await t.pumpWidget(const SizedBox());await t.pump();
 });
}}
