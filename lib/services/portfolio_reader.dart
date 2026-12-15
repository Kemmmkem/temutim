import 'dart:async';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/student_profile.dart';
import 'account_service.dart';

class PortfolioAttachment {
  const PortfolioAttachment({
    required this.bucket,
    required this.path,
    required this.name,
    required this.size,
    required this.contentType,
    required this.usesSupabase,
  });
  final String bucket, path, name, contentType;
  final int size;
  final bool usesSupabase;
  static PortfolioAttachment parse(String uid, Map<String, dynamic> metadata) {
    final path = metadata['path'],
        name = metadata['name'],
        size = metadata['size'],
        type = metadata['contentType'],
        storedBucket = metadata['bucket'];
    final portfolioPrefix = 'portfolios/$uid/';
    final certificatePrefix = 'certificates/$uid/';
    final legacyBucket = path is String && path.startsWith(certificatePrefix)
        ? 'certificates'
        : 'portfolios';
    final usesSupabase = storedBucket != null;
    final bucket = usesSupabase ? storedBucket : legacyBucket;
    final legacyPrefix = bucket == 'certificates'
        ? certificatePrefix
        : portfolioPrefix;
    final validPath =
        path is String &&
        (usesSupabase
            ? path.startsWith('$uid/') &&
                  RegExp(r'^[0-9a-f]{32}\.[a-zA-Z0-9]{1,10}$')
                      .hasMatch(path.substring(path.indexOf('/') + 1))
            : path.startsWith(legacyPrefix) &&
                  RegExp(r'^[0-9a-f]{32}$')
                      .hasMatch(path.substring(legacyPrefix.length)));
    if (uid.isEmpty ||
        uid.contains('/') ||
        !['portfolios', 'certificates'].contains(bucket) ||
        !validPath ||
        name is! String ||
        name.isEmpty ||
        name.length > 160 ||
        size is! int ||
        size <= 0 ||
        size > 10485760 ||
        !['application/pdf', 'image/jpeg', 'image/png'].contains(type)) {
      throw const ProfileProblem(
        'Lampiran ini tidak valid. Ganti melalui Edit profil.',
      );
    }
    return PortfolioAttachment(
      bucket: bucket,
      path: path,
      name: name,
      size: size,
      contentType: type,
      usesSupabase: usesSupabase,
    );
  }

  void checkBytes(Uint8List bytes) {
    final file = PortfolioSelection.checked(name, bytes);
    if (bytes.length != size || file.contentType != contentType) {
      throw const ProfileProblem(
        'Isi lampiran tidak sesuai. Ganti melalui Edit profil.',
      );
    }
  }
}

abstract class PortfolioReader {
  Future<Uint8List> read(AccountUser user, Map<String, dynamic> metadata);
}

class SupabasePortfolioReader implements PortfolioReader {
  SupabasePortfolioReader({required this._client});
  final SupabaseClient _client;

  @override
  Future<Uint8List> read(
    AccountUser user,
    Map<String, dynamic> metadata,
  ) async {
    final attachment = PortfolioAttachment.parse(user.uid, metadata);
    final current = _client.auth.currentUser;
    if (!attachment.usesSupabase ||
        current == null ||
        current.id != user.uid ||
        current.emailConfirmedAt == null ||
        !RegExp(r'^[^\s@]+@(student\.)?upi\.edu$')
            .hasMatch(current.email ?? '')) {
      throw const ProfileProblem(
        'Masuk dengan akun UPI terverifikasi terlebih dahulu.',
      );
    }
    try {
      final data = await _client.storage
          .from(attachment.bucket)
          .download(attachment.path)
          .timeout(const Duration(seconds: 30));
      attachment.checkBytes(data);
      return data;
    } on ProfileProblem {
      rethrow;
    } on TimeoutException {
      throw const ProfileProblem('File belum dapat dibuka. Coba lagi.');
    } on StorageException {
      throw const ProfileProblem(
        'File belum dapat dibuka. Periksa akses dan coba lagi.',
      );
    } catch (_) {
      throw const ProfileProblem('File belum dapat dibuka. Coba lagi.');
    }
  }
}
