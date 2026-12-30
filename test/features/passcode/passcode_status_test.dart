import 'package:bonde/core/constants/endpoints.dart';
import 'package:bonde/core/errors/api_failure.dart';
import 'package:bonde/core/network/api_client.dart';
import 'package:bonde/features/passcode/data/passcode_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _Api extends Mock implements ApiClient {}

void main() {
  for (final value in [true, false, null, 'true']) {
    test('passcode status $value is never guessed', () async {
      final api = _Api();
      when(() => api.get<Map<String, dynamic>>(Endpoints.passcode)).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: Endpoints.passcode),
          data: {'hasPasscode': value},
        ),
      );
      final repository = PasscodeRepository(api);
      if (value is bool) {
        expect(await repository.hasPasscode(), value);
      } else {
        await expectLater(repository.hasPasscode(), throwsA(isA<ApiFailure>()));
      }
    });
  }
}
