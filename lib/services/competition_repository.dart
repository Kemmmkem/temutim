import 'dart:typed_data';

import '../models/competition.dart';

abstract class CompetitionRepository {
  String newId();
  Stream<List<Competition>> watchForAdmin();
  Stream<List<Competition>> watchPublished({DateTime? now});
  Future<String> uploadPoster({
    required String competitionId,
    required String fileName,
    required Uint8List bytes,
  });
  Future<void> deletePoster(String path);
  Future<Competition> save(Competition value, {required int expectedRevision});
}
