class CodeDelivery {
  const CodeDelivery({this.retryAfterSeconds = 60});
  final int retryAfterSeconds;
}

abstract class EmailCodeService {
  Future<CodeDelivery> send();
  Future<void> verify(String code);
}
