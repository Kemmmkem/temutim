import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/screens/account_session.dart';

void main() {
  test('akun mahasiswa terverifikasi langsung membuka area akun', () {
    expect(
      shouldOpenAccountAreaOnStart(
        emailVerified: true,
        isLecturer: false,
        isAdmin: false,
        openAreaOnStart: true,
      ),
      isTrue,
    );
  });

  test('sesi mahasiswa biasa tetap dapat menampilkan layar verifikasi', () {
    expect(
      shouldOpenAccountAreaOnStart(
        emailVerified: true,
        isLecturer: false,
        isAdmin: false,
        openAreaOnStart: false,
      ),
      isFalse,
    );
  });

  test('akun yang belum terverifikasi tetap berada di layar verifikasi', () {
    expect(
      shouldOpenAccountAreaOnStart(
        emailVerified: false,
        isLecturer: false,
        isAdmin: false,
        openAreaOnStart: true,
      ),
      isFalse,
    );
  });
}
