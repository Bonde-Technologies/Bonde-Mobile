import 'package:bonde/features/auth/presentation/session_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';
import '../../../../../../test/features/finance/secure_card_screen_test.dart' as f;
import '../../../../../../test/helpers/passcode_entry_fakes.dart';
import 'before/lib/features/finance/secure_card_screen.dart';
void main(){
 for(final scene in ['loading','subframe','error','timeout']){
 testWidgets('baseline $scene recovery gap',(t)async{
 final session=EntrySession(unlocked:true);final platform=f.TestWebViewPlatform();platform.autoFinish=scene!='loading'&&scene!='timeout';WebViewPlatform.instance=platform;
 addTearDown(()async{if(platform.creations>0&&!platform.controller.cleared.isCompleted)platform.controller.cleared.complete();await t.pumpWidget(const SizedBox());await t.pump();await session.close();});
 await t.pumpWidget(MaterialApp(builder:(_,child)=>BlocProvider<SessionCubit>.value(value:session.cubit,child:child!),home:const SecureCardScreen(session:{'token':'fixture','cardId':'fixture'},production:false,baseUrl:'https://api.usebonde.com')));await t.pump(const Duration(milliseconds:200));
 if(scene=='loading'){expect(find.text('Opening secure card view'),findsOneWidget);}
 if(scene=='subframe'){platform.navigation.resourceError!(const WebResourceError(errorCode:-1,description:'synthetic',isForMainFrame:false));await t.pump();expect(find.text('Protected provider frame'),findsNothing);}
 if(scene=='error'){platform.navigation.resourceError!(const WebResourceError(errorCode:-1,description:'synthetic',isForMainFrame:true));await t.pump();expect(find.text('Back to Card Details'),findsOneWidget);}
 if(scene=='timeout'){await t.pump(const Duration(seconds:21));expect(find.text('Secure view unavailable'),findsOneWidget);}
 });}
}
