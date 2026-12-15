int? firstFreePosition(int capacity, Set<int> occupied) {
  if (capacity < 1 || capacity > 100) {
    throw ArgumentError.value(capacity, 'capacity');
  }
  for (var position = 0; position < capacity; position++) {
    if (!occupied.contains(position)) return position;
  }
  return null;
}

class ActivityMembership {
  const ActivityMembership({
    required this.invitationId,
    required this.studentUid,
    required this.studentName,
    required this.roleIndex,
    required this.position,
    required this.joinedAt,
  });
  final String invitationId, studentUid, studentName;
  final int roleIndex, position;
  final DateTime joinedAt;
  String get slotId => '$roleIndex-$position';
  bool get isValid =>
      invitationId.isNotEmpty &&
      studentUid.isNotEmpty &&
      !studentUid.contains('/') &&
      studentName.trim().isNotEmpty &&
      studentName.length <= 100 &&
      roleIndex >= 0 &&
      roleIndex < 5 &&
      position >= 0 &&
      position < 100;
}
