import 'package:bonde/core/theme/app_theme.dart';
import 'entry_audit_test.dart' as entry;
import 'package:bonde/core/di/di.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/network/paginated_response.dart';
import 'package:bonde/features/cards/data/card_models.dart';
import 'package:bonde/features/cards/data/cards_repository.dart';
import 'package:bonde/features/chats/data/chat_models.dart';
import 'package:bonde/features/chats/data/chats_repository.dart';
import 'package:bonde/features/chats/presentation/chat_payment_screen.dart';
import 'package:bonde/features/profile/data/nigeria_geo.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';



class _Chats extends Mock implements ChatsRepository {}

class _Cards extends Mock implements CardsRepository {}

class _Api extends Mock implements ApiClient {}

const address = {
  'id': 'address-1',
  'recipientName': 'Amina Sule',
  'recipientPhone': '+2348000000001',
  'street': '10 Test Road',
  'addressLine2': '',
  'city': 'Lagos',
  'region': 'Lagos',
  'lga': 'Lagos Island',
  'country': 'Nigeria',
  'postalCode': '00100',
  'isDefault': true,
};


void main(){
 testWidgets('AI payment preparation and address form captures',(tester)async{
 await entry.setup(tester);final key=GlobalKey();final chats=_Chats(),cards=_Cards(),api=_Api();
 getIt.registerSingleton<ApiClient>(api);
 NigeriaGeo.instanceForTesting=NigeriaGeo({'Nigeria':{'Lagos':['Ikeja','Ikorodu','Lagos Island']}});
 addTearDown(()async{NigeriaGeo.instanceForTesting=null;await getIt.reset();});
 when(()=>chats.paymentInstructions('chat','message','item')).thenAnswer((_)async=>{'merchant':'Shop','amount':'10.00','currency':'NGN','instructions':'Use the merchant checkout.','requiresDelivery':true,'deliveryAddress':address,'recipient':{'name':'Amina Sule','phone':'+2348000000001'}});
 when(()=>cards.list(pageSize:100,filter:'effectiveStatus:ACTIVE')).thenAnswer((_)async=>const PaginatedResponse<CardDto>(items:[],total:0,page:1,pageSize:100,totalPages:0));
 await tester.pumpWidget(RepaintBoundary(key:key,child:MaterialApp(debugShowCheckedModeBanner:false,theme:BondeTheme.dark(),home:ChatPaymentScreen(chatId:'chat',messageId:'message',product:const ChatProduct(id:'item',title:'Item',merchant:'Shop',amount:'10.00',currency:'NGN'),repository:chats,cardsRepository:cards))));
 await entry.capture(tester,key,'ai-payment-delivery');
 await tester.tap(find.text('Confirm delivery details'));await tester.pumpAndSettle();
 await entry.capture(tester,key,'ai-payment-confirmed');
 await tester.tap(find.text('Edit delivery address'));await tester.pumpAndSettle();
 await entry.capture(tester,key,'ai-address-form');
 });
}
