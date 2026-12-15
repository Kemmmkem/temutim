enum CompetitionStatus {
  draft,
  scheduled,
  published,
  ended,
  archived;

  String get label => switch (this) {
    draft => 'Draft',
    scheduled => 'Terjadwal',
    published => 'Terbit',
    ended => 'Berakhir',
    archived => 'Arsip',
  };

  static CompetitionStatus parse(Object? value) => values.firstWhere(
    (status) => status.name == value,
    orElse: () => throw const CompetitionProblem(
      'Data lomba memiliki status yang tidak dikenal.',
    ),
  );
}

class CompetitionProblem implements Exception {
  const CompetitionProblem(this.message, {this.code = 'invalid-competition'});
  final String code;
  final String message;
}

class Competition {
  const Competition({
    required this.id,
    required this.title,
    required this.organizer,
    required this.category,
    required this.level,
    required this.description,
    required this.registrationUrl,
    required this.registrationDeadline,
    required this.status,
    required this.creatorUid,
    required this.lastEditorUid,
    required this.revision,
    this.posterUrl,
    this.eventStart,
    this.eventEnd,
    this.publicationAt,
    this.publishedAt,
    this.createdAt,
    this.updatedAt,
    this.targetAudience = const ['student'],
    this.schemaVersion = 1,
  });

  final String id;
  final int schemaVersion;
  final String title;
  final String organizer;
  final String category;
  final String level;
  final String description;
  final String registrationUrl;
  final String? posterUrl;
  final DateTime registrationDeadline;
  final DateTime? eventStart;
  final DateTime? eventEnd;
  final DateTime? publicationAt;
  final CompetitionStatus status;
  final List<String> targetAudience;
  final String creatorUid;
  final String lastEditorUid;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final DateTime? publishedAt;
  final int revision;

  bool get isDraft => status == CompetitionStatus.draft;

  bool isVisibleToStudents(DateTime now) =>
      status == CompetitionStatus.published &&
      registrationDeadline.isAfter(now) &&
      targetAudience.contains('student');

  List<String> publicationErrors(DateTime now) {
    final errors = <String>[];
    if (title.trim().isEmpty || title.trim().length > 120) {
      errors.add('Isi nama lomba maksimal 120 karakter.');
    }
    if (organizer.trim().isEmpty || organizer.trim().length > 120) {
      errors.add('Isi nama penyelenggara maksimal 120 karakter.');
    }
    if (category.trim().isEmpty) errors.add('Pilih kategori lomba.');
    if (level.trim().isEmpty) errors.add('Pilih tingkat lomba.');
    if (description.trim().isEmpty || description.trim().length > 4000) {
      errors.add('Isi deskripsi lomba maksimal 4.000 karakter.');
    }
    final uri = Uri.tryParse(registrationUrl.trim());
    if (uri == null ||
        !uri.hasScheme ||
        !{'https', 'http'}.contains(uri.scheme) ||
        uri.host.isEmpty) {
      errors.add('Gunakan tautan pendaftaran resmi yang valid.');
    }
    if (!registrationDeadline.isAfter(now)) {
      errors.add('Tenggat pendaftaran harus berada di masa mendatang.');
    }
    if (eventStart != null &&
        eventEnd != null &&
        eventEnd!.isBefore(eventStart!)) {
      errors.add('Tanggal selesai kegiatan tidak boleh sebelum tanggal mulai.');
    }
    if (status == CompetitionStatus.scheduled &&
        (publicationAt == null || !publicationAt!.isAfter(now))) {
      errors.add('Jadwal publikasi harus berada di masa mendatang.');
    }
    return errors;
  }

  bool matches(
    String query, {
    CompetitionStatus? statusFilter,
    String? categoryFilter,
  }) {
    final normalized = query.trim().toLowerCase();
    return (statusFilter == null || status == statusFilter) &&
        (categoryFilter == null || category == categoryFilter) &&
        (normalized.isEmpty ||
            '$title $organizer $category $level'.toLowerCase().contains(
              normalized,
            ));
  }

  Competition copyWith({
    String? id,
    String? title,
    String? organizer,
    String? category,
    String? level,
    String? description,
    String? registrationUrl,
    String? posterUrl,
    bool clearPoster = false,
    DateTime? registrationDeadline,
    DateTime? eventStart,
    DateTime? eventEnd,
    DateTime? publicationAt,
    bool clearPublicationAt = false,
    CompetitionStatus? status,
    List<String>? targetAudience,
    String? creatorUid,
    String? lastEditorUid,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? publishedAt,
    int? revision,
  }) => Competition(
    id: id ?? this.id,
    title: title ?? this.title,
    organizer: organizer ?? this.organizer,
    category: category ?? this.category,
    level: level ?? this.level,
    description: description ?? this.description,
    registrationUrl: registrationUrl ?? this.registrationUrl,
    posterUrl: clearPoster ? null : posterUrl ?? this.posterUrl,
    registrationDeadline: registrationDeadline ?? this.registrationDeadline,
    eventStart: eventStart ?? this.eventStart,
    eventEnd: eventEnd ?? this.eventEnd,
    publicationAt: clearPublicationAt
        ? null
        : publicationAt ?? this.publicationAt,
    status: status ?? this.status,
    targetAudience: targetAudience ?? this.targetAudience,
    creatorUid: creatorUid ?? this.creatorUid,
    lastEditorUid: lastEditorUid ?? this.lastEditorUid,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    publishedAt: publishedAt ?? this.publishedAt,
    revision: revision ?? this.revision,
  );
}

bool competitionTransitionAllowed(
  CompetitionStatus from,
  CompetitionStatus to,
) => switch (from) {
  CompetitionStatus.draft => {
    CompetitionStatus.draft,
    CompetitionStatus.scheduled,
    CompetitionStatus.published,
    CompetitionStatus.archived,
  }.contains(to),
  CompetitionStatus.scheduled => {
    CompetitionStatus.draft,
    CompetitionStatus.scheduled,
    CompetitionStatus.published,
    CompetitionStatus.archived,
  }.contains(to),
  CompetitionStatus.published => {
    CompetitionStatus.draft,
    CompetitionStatus.published,
    CompetitionStatus.ended,
    CompetitionStatus.archived,
  }.contains(to),
  CompetitionStatus.ended => {
    CompetitionStatus.ended,
    CompetitionStatus.archived,
  }.contains(to),
  CompetitionStatus.archived => {
    CompetitionStatus.published,
    CompetitionStatus.archived,
  }.contains(to),
};
