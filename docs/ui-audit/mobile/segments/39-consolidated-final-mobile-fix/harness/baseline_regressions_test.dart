import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:bonde/core/services/profile_preferences.dart';
import '../../../../../../test/helpers/billing_fixtures.dart';
import '../before-widgets/billing_screens.dart';
import '../before-widgets/hosted_checkout_screen.dart';
void main(){
 late BillingFixture f;
 setUp(()async{f=BillingFixture();await f.setup();});
 tearDown(()async=>f.dispose());
 testWidgets('baseline manual-renewal label opens cancellation confirmation',(t)async{
  f.summary['renewalMethod']='EXTERNAL_MANUAL';await f.mount(t,const BillingScreen());
  await billingReveal(t,'Manual renewal');await t.tap(find.text('Manual renewal'));await t.pumpAndSettle();
  expect(find.text('Cancel subscription?'),findsOneWidget);expect(find.text('Bank-transfer payments'),findsNothing);expect(f.cancels,0);
 });
 testWidgets('baseline cancellation discards raced success',(t)async{
  await f.rememberOrder();f.cancelStatus='SUCCESS';await f.mount(t,const PurchaseScreen(productId:'pack-50'));
  await billingReveal(t,'Cancel pending purchase');await t.tap(find.text('Cancel pending purchase'));await t.pumpAndSettle();
  expect(find.text('Purchase successful'),findsNothing);
  expect((ProfilePreferences.instance.value['purchase.pack-50'] as Map)['id'],isNull);expect(f.cancels,1);
 });
 testWidgets('baseline selected pack has no checked semantics',(t)async{
  await f.mount(t,const CreditPacksScreen());await t.tap(find.text('10 credits'));await t.pumpAndSettle();
  expect(find.byWidgetPredicate((w)=>w is Semantics&&w.properties.checked==true),findsNothing);
 });
 testWidgets('baseline empty catalogue has no dedicated guidance',(t)async{
  f.catalog['packs']=<Map<String,dynamic>>[];await f.mount(t,const CreditPacksScreen());
  expect(find.textContaining('No credit packs'),findsNothing);
 });
 testWidgets('baseline child return leaves billing summary stale',(t)async{
  final router=GoRouter(routes:[GoRoute(path:'/',builder:(_,_)=>const BillingScreen()),GoRoute(path:'/app/profile/credits',builder:(context,_)=>Scaffold(body:TextButton(onPressed:(){f.summary['billingEmail']='updated@example.test';context.pop();},child:const Text('Finish'))))]);
  addTearDown(router.dispose);await f.mount(t,MaterialApp.router(routerConfig:router));final reads=f.reads;
  await billingReveal(t,'Manage AI credits');await t.tap(find.text('Manage AI credits'));await t.pumpAndSettle();await t.tap(find.text('Finish'));await t.pumpAndSettle();
  expect(f.reads,reads);expect(find.text('updated@example.test'),findsNothing);
 });
 testWidgets('baseline invalid checkout has no explicit recovery action',(t)async{
  await f.mount(t,const HostedCheckoutScreen(checkout:{'provider':'flutterwave','authorizationUrl':'https://invalid.example.test/checkout'},returnHost:'api.example.test'));
  expect(find.text('Return to purchase'),findsNothing);
 });
}
