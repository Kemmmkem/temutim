import 'package:cloud_functions/cloud_functions.dart';

import 'account_service.dart';

const emailCodeEnabled = bool.fromEnvironment('TEMUTIM_EMAIL_CODE');

class CodeDelivery {
  const CodeDelivery({this.retryAfterSeconds = 60});
  final int retryAfterSeconds;
}

abstract class EmailCodeService {
  Future<CodeDelivery> send();
  Future<void> verify(String code);
}

typedef EmailCodeCall = Future<Map<String, dynamic>> Function(
  String name,
  Map<String, dynamic> data,
);

class FirebaseEmailCodeService implements EmailCodeService {
  FirebaseEmailCodeService({EmailCodeCall? call})
    : _call = call ?? _firebaseCall;
  final EmailCodeCall _call;
  static Future<Map<String, dynamic>> _firebaseCall(
    String name,
    Map<String, dynamic> data,
  ) async {
    final response = await FirebaseFunctions.instanceFor(
      region: 'asia-southeast1',
    ).httpsCallable(name).call<Map<String, dynamic>>(data);
    return response.data;
  }

  @override
  Future<CodeDelivery> send() async {
    try {
      final response = await _call('sendEmailCode', {});
      return CodeDelivery(
        retryAfterSeconds: (response['retryAfterSeconds'] as num? ?? 60)
            .toInt()
            .clamp(1, 3600),
      );
    } catch (error) {
      throw emailCodeProblem(error);
    }
  }

  @override
  Future<void> verify(String code) async {
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      throw const AccountProblem(
        'invalid-code',
        'Masukkan kode 6 digit terlebih dahulu.',
      );
    }
    try {
      final response = await _call('verifyEmailCode', {'code': code});
      if (response['verified'] != true) {
        throw const AccountProblem(
          'not-verified',
          'Email belum terverifikasi. Coba lagi.',
        );
      }
    } catch (error) {
      throw emailCodeProblem(error);
    }
  }
}

AccountProblem emailCodeProblem(Object error) {
  if (error is AccountProblem) return error;
  if (error is! FirebaseFunctionsException) return accountProblem(error);
  return AccountProblem(error.code, switch (error.code) {
    'not-found' || 'unimplemented' || 'failed-precondition' =>
      'Layanan kode email belum diaktifkan. Hubungi pengelola TemuTim.',
    'invalid-argument' =>
      'Kode belum cocok atau sudah kedaluwarsa. Periksa email terbaru.',
    'resource-exhausted' =>
      'Batas percobaan tercapai. Tunggu sebelum meminta kode baru.',
    'unauthenticated' => 'Sesi berakhir. Kembali ke Masuk untuk melanjutkan.',
    'unavailable' ||
    'deadline-exceeded' => 'Periksa koneksi internetmu, lalu coba lagi.',
    'aborted' => 'Verifikasi sedang diproses. Tunggu sebentar lalu coba lagi.',
    _ => 'Kode belum dapat diproses. Coba lagi sebentar.',
  });
}
