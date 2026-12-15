const { createHash } = require('node:crypto');
const { FieldValue } = require('firebase-admin/firestore');

const SCHEMA_VERSION = 1;
const PROGRAMS = new Set([
  'bisnis-digital', 'kewirausahaan', 'desain-produk-industri', 'pgsd', 'pgpaud',
]);
const SKILLS = new Set([
  'riset', 'desain', 'pitching', 'penulisan', 'pemrograman', 'analisis-data',
]);
const INTERESTS = new Set([
  'business-case', 'karya-ilmiah', 'hackathon', 'desain-ui-ux',
]);
const ACTIVITY_TYPES = new Set(['scientific', 'community']);
const COMPETITION_CATEGORIES = new Set([
  'Business case', 'Karya ilmiah', 'Hackathon', 'Desain UI/UX', 'PKM',
  'Data science', 'Esai', 'Debat', 'Inovasi teknologi',
]);
const COMPETITION_STATUSES = new Set([
  'draft', 'scheduled', 'published', 'ended', 'archived',
]);
const INVITATION_STATUSES = new Set([
  'pending', 'sent', 'accepted', 'rejected',
]);
const EMPTY_METRICS = {
  profiles: { total: 0, complete: 0, byProgram: {}, bySkill: {}, byInterest: {} },
  readiness: { active: 0, byActivityType: {} },
  collaboration: {
    teamNeeds: 0, lecturerActivities: 0, requestedPositions: 0,
    filledPositions: 0, uniqueStudents: 0,
  },
  invitations: { pending: 0, sent: 0, accepted: 0, rejected: 0 },
  competitions: { total: 0, byStatus: {}, byCategory: {} },
};

function hash(value) {
  return createHash('sha256').update(value).digest('hex');
}

function positiveInt(value) {
  return Number.isSafeInteger(value) && value > 0 ? value : 0;
}

function categoryCounts(values, allowed) {
  const result = {};
  if (!Array.isArray(values)) return result;
  for (const value of new Set(values)) {
    if (typeof value === 'string' && allowed.has(value)) result[value] = 1;
  }
  return result;
}

function contributionFor(sourceKey, data) {
  if (!data || typeof data !== 'object') return null;
  const parts = sourceKey.split('/');
  const collection = parts.at(-2);
  switch (collection) {
    case 'users': {
      if (data.schemaVersion !== 1) return null;
      const program = PROGRAMS.has(data.programStudyId) ? data.programStudyId : null;
      const skills = categoryCounts(data.skillIds, SKILLS);
      const interests = categoryCounts(data.interestIds, INTERESTS);
      const complete = typeof data.fullName === 'string' && data.fullName.trim() !== ''
        && typeof data.nim === 'string' && /^\d{5,20}$/.test(data.nim)
        && program !== null && Object.keys(skills).length > 0
        && Object.keys(interests).length > 0;
      return {
        profiles: {
          total: 1,
          complete: complete ? 1 : 0,
          byProgram: program ? { [program]: 1 } : {},
          bySkill: skills,
          byInterest: interests,
        },
      };
    }
    case 'studentDirectory': {
      if (data.schemaVersion !== 1 || data.active !== true) return null;
      return {
        readiness: {
          active: 1,
          byActivityType: categoryCounts(data.activityTypes, ACTIVITY_TYPES),
        },
      };
    }
    case 'teamNeeds':
      return data.schemaVersion === 1 ? {
        collaboration: { teamNeeds: 1, requestedPositions: positiveInt(data.additionalMembers) },
      } : null;
    case 'activities':
      return [1, 2, 3].includes(data.schemaVersion) ? {
        collaboration: { lecturerActivities: 1, requestedPositions: positiveInt(data.studentCount) },
      } : null;
    case 'roster':
      return parts.at(-1) === 'state' ? {
        collaboration: { filledPositions: positiveInt(data.acceptedCount) },
      } : null;
    case 'members':
      return { collaboration: {} };
    case 'lecturerInvitations':
      return INVITATION_STATUSES.has(data.status)
        ? { invitations: { [data.status]: 1 } }
        : null;
    case 'competitions':
      if (data.schemaVersion !== 1 || !COMPETITION_STATUSES.has(data.status)) return null;
      return {
        competitions: {
          total: 1,
          byStatus: { [data.status]: 1 },
          byCategory: COMPETITION_CATEGORIES.has(data.category) ? { [data.category]: 1 } : {},
        },
      };
    default:
      return null;
  }
}

function sourceVersion(data, eventTime) {
  const value = data?.updatedAt || data?.createdAt || data?.joinedAt;
  const millis = value && typeof value.toMillis === 'function'
    ? value.toMillis()
    : eventTime;
  return {
    millis: Number.isFinite(millis) ? millis : Date.now(),
    revision: Number.isSafeInteger(data?.revision) ? data.revision : 0,
  };
}

function studentIdForSource(sourceKey) {
  const parts = sourceKey.split('/');
  if (parts.at(-2) === 'members') return parts.at(-1);
  if (parts.at(-2) === 'teamNeeds') return parts[1];
  return null;
}

function isNewer(left, right) {
  return left.millis > right.millis
    || (left.millis === right.millis && left.revision > right.revision);
}

function addDelta(target, value, sign) {
  if (!value || typeof value !== 'object') return;
  for (const [key, amount] of Object.entries(value)) {
    if (typeof amount === 'number' && Number.isFinite(amount)) {
      target[key] = (target[key] || 0) + sign * amount;
    } else if (amount && typeof amount === 'object' && !Array.isArray(amount)) {
      target[key] ??= {};
      addDelta(target[key], amount, sign);
    }
  }
}

function applyDelta(current, delta) {
  const result = structuredClone(current || EMPTY_METRICS);
  addDelta(result, delta, 1);
  const clamp = (node) => {
    for (const [key, value] of Object.entries(node)) {
      if (value && typeof value === 'object') clamp(value);
      else if (typeof value === 'number' && value < 0) node[key] = 0;
    }
  };
  clamp(result);
  return result;
}

async function applyAdminMetricEvent({
  db,
  eventId,
  sourceKey,
  before,
  after,
  eventTime = Date.now(),
}) {
  const safeSourceId = hash(sourceKey);
  const sourceRef = db.collection('adminMetricSources').doc(safeSourceId);
  const eventRef = db.collection('adminMetricProcessedEvents').doc(hash(eventId));
  const aggregateRef = db.collection('adminDashboardMetrics').doc('current');
  const afterContribution = contributionFor(sourceKey, after);
  const nextVersion = after
    ? sourceVersion(after, eventTime)
    : { millis: eventTime, revision: Number.isSafeInteger(before?.revision) ? before.revision : 0 };

  // Invalid legacy data is deliberately ignored instead of corrupting totals.
  const normalizedAfter = afterContribution || {};

  return db.runTransaction(async (transaction) => {
    const eventSnapshot = await transaction.get(eventRef);
    if (eventSnapshot.exists) return false;
    const sourceSnapshot = await transaction.get(sourceRef);
    const aggregateSnapshot = await transaction.get(aggregateRef);
    const previousState = sourceSnapshot.exists ? sourceSnapshot.data() : null;
    const previousVersion = previousState?.version;
    if (previousVersion && !isNewer(nextVersion, previousVersion)) {
      transaction.create(eventRef, { processedAt: FieldValue.serverTimestamp() });
      return false;
    }

    const previousContribution = previousState?.contribution || null;
    const delta = {};
    addDelta(delta, previousContribution, -1);
    addDelta(delta, normalizedAfter, 1);

    const oldMember = previousState?.memberHash || null;
    const studentId = after ? studentIdForSource(sourceKey) : null;
    const newMember = studentId ? hash(studentId) : null;
    const memberChanges = new Map();
    if (oldMember && oldMember !== newMember) memberChanges.set(oldMember, -1);
    if (newMember && newMember !== oldMember) memberChanges.set(newMember, 1);
    const memberRefs = new Map([...memberChanges.keys()].map((id) => [
      id,
      db.collection('adminMetricMembers').doc(id),
    ]));
    const memberSnapshots = new Map();
    for (const [id, ref] of memberRefs) {
      memberSnapshots.set(id, await transaction.get(ref));
    }
    let uniqueStudentDelta = 0;
    const memberWrites = [];
    for (const [id, change] of memberChanges) {
      const snapshot = memberSnapshots.get(id);
      const oldCount = snapshot.exists ? positiveInt(snapshot.data().referenceCount) : 0;
      const nextCount = Math.max(0, oldCount + change);
      if (oldCount === 0 && nextCount > 0) uniqueStudentDelta += 1;
      if (oldCount > 0 && nextCount === 0) uniqueStudentDelta -= 1;
      memberWrites.push([memberRefs.get(id), nextCount]);
    }
    if (uniqueStudentDelta !== 0) {
      delta.collaboration ??= {};
      delta.collaboration.uniqueStudents = uniqueStudentDelta;
    }

    const aggregate = applyDelta(
      aggregateSnapshot.data()?.metrics,
      delta,
    );
    transaction.set(aggregateRef, {
      schemaVersion: SCHEMA_VERSION,
      metrics: aggregate,
      updatedAt: FieldValue.serverTimestamp(),
    });
    transaction.set(sourceRef, {
      version: nextVersion,
      contribution: normalizedAfter,
      ...(newMember ? { memberHash: newMember } : {}),
    });
    for (const [ref, referenceCount] of memberWrites) {
      if (referenceCount === 0) transaction.delete(ref);
      else transaction.set(ref, { referenceCount });
    }
    transaction.create(eventRef, { processedAt: FieldValue.serverTimestamp() });
    return true;
  });
}

module.exports = {
  SCHEMA_VERSION,
  applyAdminMetricEvent,
  contributionFor,
  hash,
  studentIdForSource,
};
