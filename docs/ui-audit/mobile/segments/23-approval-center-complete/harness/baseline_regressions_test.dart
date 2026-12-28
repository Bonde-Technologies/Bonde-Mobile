import 'dart:async';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/core/services/logging_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'before/lib/features/approvals/data/approval_item.dart';
import 'before/lib/features/approvals/data/approvals_repository.dart';
import 'before/lib/features/approvals/approval_detail_cubit.dart';
import 'approval_samples.dart';
class Api extends Mock implements ApiClient {}
class Log extends Mock implements LoggingService {}
Response<Map<String,dynamic>> response(Map<String,dynamic> data)=>Response(requestOptions:RequestOptions(path:'fixture'),data:data,statusCode:200);
void main(){
 TestWidgetsFlutterBinding.ensureInitialized();
 test('baseline disposed detail still attempts to publish a delayed result',()async{
 final api=Api(),log=Log();final gate=Completer<Response<Map<String,dynamic>>>();
 when(()=>api.get<Map<String,dynamic>>('/approvals/approval_1')).thenAnswer((_)=>gate.future);
 final cubit=ApprovalDetailCubit(ApprovalsRepository(api),log);final pending=cubit.load('approval_1');await cubit.close();gate.complete(response(approvalJson()));await expectLater(pending,throwsStateError);
 });
 test('baseline malformed amount and unknown state become a pending zero-value request',(){final body=approvalJson(status:'UNKNOWN');(body['transaction'] as Map<String,dynamic>).remove('amount');final item=ApprovalItem.fromJson(body);expect(item.status,ApprovalStatus.pending);expect(item.amount,'0.00');});
 test('baseline accepts a pending financial operation without reporting uncertainty',()async{
 FlutterSecureStorage.setMockInitialValues({});final api=Api();final repo=ApprovalsRepository(api);
 when(()=>api.get<Map<String,dynamic>>('/approvals/approval_1')).thenAnswer((_)async=>response(approvalJson()));
 when(()=>api.get<Map<String,dynamic>>('/finance/overview')).thenAnswer((_)async=>response({'userId':'fixture-owner'}));
 when(()=>api.post<Map<String,dynamic>>('/finance/proof',data:any(named:'data'))).thenAnswer((_)async=>response({'proof':'fixture-proof'}));
 when(()=>api.postIdempotent<Map<String,dynamic>>('/finance/operations',data:any(named:'data'),key:any(named:'key'))).thenAnswer((_)async=>response({'id':'fixture-operation','status':'PENDING'}));
 final result=await repo.decide(id:'approval_1',approve:true,passcode:'1234');expect(result.status,ApprovalStatus.pending);verify(()=>api.get<Map<String,dynamic>>('/approvals/approval_1')).called(2);
 });
}
