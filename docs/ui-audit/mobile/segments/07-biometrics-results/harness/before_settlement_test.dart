import 'package:bonde/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'biometric_result_bottom_sheet_before.dart' as old;
void main(){
 testWidgets('baseline repeated primary activates twice',(t)async{
  var calls=0;final navigator=GlobalKey<NavigatorState>();
  await t.pumpWidget(MaterialApp(navigatorKey:navigator,theme:BondeTheme.dark(),home:const Scaffold(body:Text('BASE'))));
  navigator.currentState!.push(MaterialPageRoute<void>(builder:(_)=>Scaffold(body:Builder(builder:(context)=>TextButton(onPressed:()=>old.BiometricResultBottomSheet.show(context,isSuccess:false,onPrimaryAction:()=>calls++),child:const Text('OPEN'))))));
  await t.pumpAndSettle();await t.tap(find.text('OPEN'));await t.pumpAndSettle();
  final callback=t.widget<FilledButton>(find.widgetWithText(FilledButton,'Retry')).onPressed!;callback();callback();await t.pumpAndSettle();
  expect(calls,2);print('Reproduced: duplicate primary callback count=$calls; underlying owner visible=${find.text('OPEN').evaluate().isNotEmpty}; base visible=${find.text('BASE').evaluate().isNotEmpty}');
 });
}
