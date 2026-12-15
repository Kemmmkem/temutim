const { initializeApp } = require('firebase-admin/app');
const { FieldValue, Timestamp, getFirestore } = require('firebase-admin/firestore');
const { onDocumentWritten } = require('firebase-functions/v2/firestore');
const { onSchedule } = require('firebase-functions/v2/scheduler');
const { applyAdminMetricEvent } = require('./admin-metrics');

initializeApp();

function metricsTrigger(document) {
  return onDocumentWritten(
    { document, region: 'asia-southeast2', retry: true },
    async (event) => {
      const before = event.data?.before.exists ? event.data.before.data() : null;
      const after = event.data?.after.exists ? event.data.after.data() : null;
      await applyAdminMetricEvent({
        db: getFirestore(),
        eventId: event.id,
        sourceKey: event.data?.after.ref.path || event.data?.before.ref.path,
        before,
        after,
        eventTime: Date.parse(event.time),
      });
    },
  );
}

exports.aggregateStudentProfiles = metricsTrigger('users/{uid}');
exports.aggregateStudentReadiness = metricsTrigger('studentDirectory/{uid}');
exports.aggregateTeamNeeds = metricsTrigger('users/{uid}/teamNeeds/{needId}');
exports.aggregateLecturerActivities = metricsTrigger('lecturerAccounts/{lecturerUid}/activities/{activityId}');
exports.aggregateActivityRosters = metricsTrigger('lecturerAccounts/{lecturerUid}/activities/{activityId}/roster/{stateId}');
exports.aggregateActivityMembers = metricsTrigger('lecturerAccounts/{lecturerUid}/activities/{activityId}/members/{studentUid}');
exports.aggregateLecturerInvitations = metricsTrigger('lecturerInvitations/{invitationId}');
exports.aggregateCompetitions = metricsTrigger('competitions/{competitionId}');

async function transitionDue(query, targetStatus, action) {
  const db = getFirestore();
  const snapshot = await query(db).limit(200).get();
  let changed = 0;
  for (const candidate of snapshot.docs) {
    const applied = await db.runTransaction(async (transaction) => {
      const current = await transaction.get(candidate.ref);
      if (!current.exists) return false;
      const data = current.data();
      const now = Timestamp.now();
      if (
        (targetStatus === 'published' &&
          (data.status !== 'scheduled' || data.publicationAt.toMillis() > now.toMillis())) ||
        (targetStatus === 'ended' &&
          (data.status !== 'published' || data.registrationDeadline.toMillis() > now.toMillis()))
      ) {
        return false;
      }
      const revision = data.revision + 1;
      transaction.update(candidate.ref, {
        status: targetStatus,
        revision,
        lastEditorUid: 'system',
        updatedAt: FieldValue.serverTimestamp(),
        ...(targetStatus === 'published'
          ? { publishedAt: FieldValue.serverTimestamp() }
          : {}),
      });
      transaction.create(
        db.collection('adminAuditLogs').doc(`${candidate.id}_${revision}`),
        {
          schemaVersion: 1,
          actorUid: 'system',
          objectType: 'competition',
          objectId: candidate.id,
          action,
          revision,
          occurredAt: FieldValue.serverTimestamp(),
        },
      );
      return true;
    });
    if (applied) changed += 1;
  }
  return changed;
}

exports.publishScheduledCompetitions = onSchedule(
  { schedule: 'every 15 minutes', timeZone: 'Asia/Jakarta', region: 'asia-southeast2' },
  async () => transitionDue(
    (db) => db.collection('competitions')
      .where('status', '==', 'scheduled')
      .where('publicationAt', '<=', Timestamp.now())
      .orderBy('publicationAt'),
    'published',
    'publish',
  ),
);

exports.endExpiredCompetitions = onSchedule(
  { schedule: 'every 60 minutes', timeZone: 'Asia/Jakarta', region: 'asia-southeast2' },
  async () => transitionDue(
    (db) => db.collection('competitions')
      .where('status', '==', 'published')
      .where('registrationDeadline', '<=', Timestamp.now())
      .orderBy('registrationDeadline'),
    'ended',
    'end',
  ),
);
