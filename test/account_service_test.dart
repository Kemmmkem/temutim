import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:temutim/services/account_service.dart';

class TestToken extends Fake implements IdTokenResult {
  TestToken(this.values);
  final Map<String, dynamic> values;
  @override
  Map<String, dynamic>? get claims => values;
}

class TestUser extends Fake implements User {
  String? name;
  bool verified = false;
  bool failName = false;
  Map<String, dynamic> values = {};
  int verificationCalls = 0;
  bool refreshed = false;
  @override
  String get uid => 'test-student';
  @override
  String? get email => 'nadia@upi.edu';
  @override
  String? get displayName => name;
  @override
  bool get emailVerified => verified;
  @override
  Future<void> updateDisplayName(String? displayName) async {
    if (failName) throw FirebaseAuthException(code: 'network-request-failed');
    name = displayName;
  }

  @override
  Future<IdTokenResult> getIdTokenResult([bool forceRefresh = false]) async {
    refreshed = forceRefresh;
    return TestToken(values);
  }

  @override
  Future<void> sendEmailVerification([ActionCodeSettings? settings]) async {
    verificationCalls++;
  }

  @override
  Future<void> reload() async {
    verified = true;
  }
}

class TestCredential extends Fake implements UserCredential {
  TestCredential(this.value);
  final User value;
  @override
  User? get user => value;
}

class TestAuth extends Fake implements FirebaseAuth {
  TestUser? user;
  String? sentEmail;
  String? sentPassword;
  String? resetFailure;
  String? signInFailure;
  int creates = 0;
  int signOuts = 0;
  bool failName = false;
  @override
  User? get currentUser => user;
  @override
  Future<void> setLanguageCode(String? code) async {}
  @override
  Future<UserCredential> createUserWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    creates++;
    sentEmail = email;
    sentPassword = password;
    user = TestUser()..failName = failName;
    return TestCredential(user!);
  }

  @override
  Future<UserCredential> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    if (signInFailure != null) {
      throw FirebaseAuthException(code: signInFailure!);
    }
    sentEmail = email;
    sentPassword = password;
    user ??= TestUser();
    return TestCredential(user!);
  }

  @override
  Future<void> signOut() async {
    signOuts++;
    user = null;
  }

  @override
  Future<void> sendPasswordResetEmail({
    required String email,
    ActionCodeSettings? actionCodeSettings,
  }) async {
    sentEmail = email;
    if (resetFailure != null) throw FirebaseAuthException(code: resetFailure!);
  }
}

void main() {
  test('Daftar menormalisasi email tanpa mengubah kata sandi atau memberi akses dosen', () async {
    final auth = TestAuth();
    final service = FirebaseAccountService(auth: auth);
    final result = await service.registerStudent(
      name: ' Nadia ',
      email: ' NADIA@UPI.EDU ',
      password: ' sandi123 ',
    );
    expect(auth.sentEmail, 'nadia@upi.edu');
    expect(auth.sentPassword, ' sandi123 ');
    expect(result.user.name, 'Nadia');
    expect(result.user.isLecturer, isFalse);
    expect(result.user.emailVerified, isFalse);
  });

  test('Domain berbeda ditolak sebelum SDK membuat akun', () async {
    final auth = TestAuth();
    await expectLater(
      FirebaseAccountService(auth: auth).registerStudent(
        name: 'Nadia',
        email: 'nadia@upi.edu.example',
        password: 'sandi123',
      ),
      throwsA(isA<AccountProblem>()),
    );
    expect(auth.creates, 0);
  });

  test(
    'Kegagalan menyimpan nama tidak menyembunyikan akun yang sudah dibuat',
    () async {
      final auth = TestAuth()..failName = true;
      final result = await FirebaseAccountService(auth: auth).registerStudent(
        name: 'Nadia',
        email: 'nadia@upi.edu',
        password: 'sandi123',
      );
      expect(result.user.uid, 'test-student');
      expect(result.warning, isNotNull);
      expect(auth.creates, 1);
    },
  );

  test(
    'Kartu dosen tidak dapat mengangkat akun mahasiswa menjadi dosen',
    () async {
      final auth = TestAuth();
      await expectLater(
        FirebaseAccountService(
          auth: auth,
        ).signIn(email: 'nadia@upi.edu', password: 'sandi123', lecturer: true),
        throwsA(
          isA<AccountProblem>().having(
            (e) => e.code,
            'code',
            'lecturer-access-required',
          ),
        ),
      );
      expect(auth.signOuts, 1);
      expect(auth.currentUser, isNull);
    },
  );

  test('Claim dosen dari token mengizinkan jalur dosen', () async {
    final auth = TestAuth()..user = (TestUser()..values = {'role': 'dosen'});
    final result = await FirebaseAccountService(auth: auth)
        .signIn(email: 'nadia@upi.edu', password: 'sandi123', lecturer: true);
    expect(result.isLecturer, isTrue);
  });

  test('Periksa verifikasi memuat ulang pengguna dan token', () async {
    final user = TestUser();
    final auth = TestAuth()..user = user;
    final result = await FirebaseAccountService(auth: auth).reloadUser();
    expect(result!.emailVerified, isTrue);
    expect(user.refreshed, isTrue);
  });

  test(
    'Reset untuk email tidak terdaftar tetap memberikan tanggapan netral',
    () async {
      final auth = TestAuth()..resetFailure = 'user-not-found';
      await FirebaseAccountService(auth: auth).resetPassword(' NADIA@UPI.EDU ');
      expect(auth.sentEmail, 'nadia@upi.edu');
    },
  );

  test('Sandi salah dan akun tidak ditemukan memakai pesan yang sama', () {
    expect(
      accountProblem(FirebaseAuthException(code: 'wrong-password')).message,
      accountProblem(FirebaseAuthException(code: 'user-not-found')).message,
    );
  });

  test('Gangguan jaringan memiliki pesan yang dapat dicoba ulang', () async {
    final auth = TestAuth()..signInFailure = 'network-request-failed';
    await expectLater(
      FirebaseAccountService(
        auth: auth,
      ).signIn(email: 'nadia@upi.edu', password: 'sandi123', lecturer: false),
      throwsA(
        isA<AccountProblem>().having(
          (e) => e.message,
          'message',
          contains('koneksi'),
        ),
      ),
    );
  });
}
