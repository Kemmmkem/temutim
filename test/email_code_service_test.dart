import 'package:flutter_test/flutter_test.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:temutim/services/account_service.dart';
import 'package:temutim/services/email_code_service.dart';

void main() {
  test('Client hanya mengirim kode, target email ditentukan server', () async {
    Map<String, dynamic>? sent;
    final service = FirebaseEmailCodeService(
      call: (name, data) async {
        expect(name, 'verifyEmailCode');
        sent = data;
        return {'verified': true};
      },
    );
    await service.verify('012345');
    expect(sent, {'code': '012345'});
  });
  test('Kode tidak lengkap tidak memanggil server', () async {
    var calls = 0;
    final service = FirebaseEmailCodeService(
      call: (_, _) async {
        calls++;
        return {};
      },
    );
    await expectLater(service.verify('123'), throwsA(isA<AccountProblem>()));
    expect(calls, 0);
  });
  test('Jeda pengiriman mengikuti respons server', () async {
    final service = FirebaseEmailCodeService(
      call: (name, data) async {
        expect(name, 'sendEmailCode');
        expect(data, isEmpty);
        return {'retryAfterSeconds': 75};
      },
    );
    expect((await service.send()).retryAfterSeconds, 75);
  });
  test(
    'Backend belum tersedia tidak ditampilkan sebagai keberhasilan',
    () async {
      final service = FirebaseEmailCodeService(
        call: (_, _) async {
          throw FirebaseFunctionsException(
            code: 'not-found',
            message: 'missing',
          );
        },
      );
      await expectLater(
        service.send(),
        throwsA(
          isA<AccountProblem>().having(
            (e) => e.message,
            'message',
            contains('belum diaktifkan'),
          ),
        ),
      );
    },
  );
}
