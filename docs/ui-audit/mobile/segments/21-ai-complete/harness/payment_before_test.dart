import 'dart:io';
import 'package:flutter/rendering.dart';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:dio/dio.dart';
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/core/theme/app_theme.dart';
import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/profile/data/nigeria_geo.dart';
import 'package:bonde/features/profile/data/profile_repository.dart';
import 'package:bonde/features/profile/data/delivery_address.dart';
import '../../../../../../test/helpers/passcode_entry_fakes.dart';
import 'capture_before_test.dart' as matrix;
import 'before/lib/features/chats/data/chat_models.dart';
import 'before/lib/features/chats/data/chats_repository.dart';
import 'before/lib/features/chats/presentation/chat_payment_screen.dart';
import 'before/lib/features/chats/presentation/service_purchase_screen.dart';
class Repo extends Mock implements ChatsRepository {}
class Cards extends Mock implements CardsRepository {}
class Api extends Mock implements ApiClient {}
class Profile extends Mock implements ProfileRepository {}
const address={'id':'address-1','recipientName':'Amina Sule','recipientPhone':'+2348000000001','street':'10 Test Road','city':'Lagos','region':'Lagos','lga':'Lagos Island','country':'Nigeria','postalCode':'00100','isDefault':true};
Future<void> snap(WidgetTester t,GlobalKey key,String name)async {
 await t.runAsync(()async{await Future<void>.delayed(const Duration(milliseconds:40));});await t.pump();
 await t.runAsync(()async{final b=key.currentContext!.findRenderObject()! as RenderRepaintBoundary;final im=await b.toImage(pixelRatio:1);final data=await im.toByteData(format:ui.ImageByteFormat.png);File('docs/ui-audit/mobile/segments/21-ai-complete/before/${t.view.physicalSize.width.toInt()}x${t.view.physicalSize.height.toInt()}-${t.platformDispatcher.textScaleFactor.toStringAsFixed(1)}-k${t.view.viewInsets.bottom.toInt()}-$name.png').writeAsBytesSync(data!.buffer.asUint8List());im.dispose();});
 t.takeException();
}
Future<void> reach(WidgetTester t,String label)async {
 final scroll = find.byType(Scrollable).first;
 await t.drag(scroll,const Offset(0,3000));await t.pumpAndSettle();
 await t.scrollUntilVisible(find.text(label),80,scrollable:scroll,maxScrolls:80);await t.pumpAndSettle();
}
void main(){for(final cfg in matrix.configs){group(cfg.name,(){
 testWidgets('assisted preparation, cards and address capture',(t)async{
 await matrix.setupCapture(t,cfg);final key=GlobalKey();final repo=Repo(),cards=Cards(),api=Api(),profile=Profile(),session=EntrySession(unlocked:true);
 getIt.registerSingleton<ApiClient>(api);NigeriaGeo.instanceForTesting=NigeriaGeo({'Nigeria':{'Lagos':['Ikeja','Ikorodu','Lagos Island']}});
 addTearDown(()async{NigeriaGeo.instanceForTesting=null;await session.close();await getIt.reset();});
 final handler=FlutterError.onError;FlutterError.onError=(d){if(d.exceptionAsString().contains('overflowed')){File('docs/ui-audit/mobile/segments/21-ai-complete/before/render-notes.log').writeAsStringSync('${cfg.name}: ${d.exceptionAsString()}\n',mode:FileMode.append);}else{handler?.call(d);}};addTearDown(()=>FlutterError.onError=handler);
 when(()=>repo.paymentInstructions('chat','message','item')).thenAnswer((_)async=>{'merchant':'Shop','amount':'10.00','currency':'NGN','instructions':'Use your funded virtual card at the merchant checkout. Activity updates after provider confirmation.','requiresDelivery':true,'deliveryAddress':address,'recipient':{'name':'Amina Sule','phone':'+2348000000001'}});
 when(()=>profile.addresses()).thenAnswer((_)async=>[DeliveryAddress.fromJson(address)]);
 when(()=>repo.setItemDeliveryAddress(any(),any(),any(),any())).thenAnswer((_)async{});
 final card=CardDto(id:'card-1',cardNumberLast4:'1234',cardType:'VIRTUAL',status:CardStatus.active,effectiveStatus:'ACTIVE',totalSpent:'5.00',balance:'100.00',createdAt:DateTime(2026),updatedAt:DateTime(2026),nickname:'Shopping card');
 when(()=>cards.list(pageSize:100,filter:'effectiveStatus:ACTIVE')).thenAnswer((_)async=>PaginatedResponse<CardDto>(items:[card],total:1,page:1,pageSize:100,totalPages:1));
 await t.pumpWidget(RepaintBoundary(key:key,child:MaterialApp(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),builder:(_,child)=>BlocProvider<SessionCubit>.value(value:session.cubit,child:child!),home:ChatPaymentScreen(chatId:'chat',messageId:'message',product:const ChatProduct(id:'item',title:'Headphone purchase',merchant:'Shop',amount:'10.00',currency:'NGN'),repository:repo,cardsRepository:cards ))));await t.pumpAndSettle();
 await snap(t,key,'ai-payment-delivery');
 await reach(t,'Confirm delivery details');await t.tap(find.text('Confirm delivery details'));await t.pumpAndSettle();
 await snap(t,key,'ai-payment-confirmed');
 
 await reach(t,'Edit delivery address');await t.tap(find.text('Edit delivery address'));await t.pumpAndSettle();
 await snap(t,key,'ai-address-form');
 });
 for(final status in ['REVIEW','PENDING','SUCCEEDED','FAILED']) testWidgets('service $status capture',(t)async{
 await matrix.setupCapture(t,cfg);final key=GlobalKey();final repo=Repo();final session=EntrySession(unlocked:true);addTearDown(session.close);
 final handler=FlutterError.onError;FlutterError.onError=(d){if(d.exceptionAsString().contains('overflowed')){File('docs/ui-audit/mobile/segments/21-ai-complete/before/render-notes.log').writeAsStringSync('${cfg.name}: ${d.exceptionAsString()}\n',mode:FileMode.append);}else{handler?.call(d);}};addTearDown(()=>FlutterError.onError=handler);
 final quote={'id':'quote-1','name':'Ikeja prepaid electricity','beneficiary':'1234567890','beneficiaryName':'Verified customer','phone':'08000000003','amount':'1000.00','fee':'25.00','total':'1025.00','expiresAt':DateTime.now().add(const Duration(minutes:5)).toIso8601String()};
 final order={'id':'order-1','status':status,'rechargeToken':'1234-5678-9012-3456','providerTransactionId':'provider-fixture-1'};
 await t.pumpWidget(RepaintBoundary(key:key,child:MaterialApp(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),builder:(_,child)=>BlocProvider<SessionCubit>.value(value:session.cubit,child:child!),home:ServicePurchaseScreen(quote:quote,repository:repo,existingOrder:status=='REVIEW'?null:order))));await t.pumpAndSettle();
 await snap(t,key,'ai-service-${status.toLowerCase()}');
 await t.pumpWidget(const SizedBox.shrink());
 });
});}}
