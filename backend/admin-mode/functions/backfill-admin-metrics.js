const { initializeApp } = require('firebase-admin/app');
const { FieldPath, FieldValue, getFirestore } = require('firebase-admin/firestore');
const { applyAdminMetricEvent, contributionFor, hash, studentIdForSource } = require('./admin-metrics');

const PAGE_SIZE = 200;

function argumentsFrom(argv) {
  const options = {};
  for (let index = 0; index < argv.length; index += 1) {
    const item = argv[index];
    if (item === '--dry-run') options.dryRun = true;
    else if (item === '--apply') options.apply = true;
    else if (item === '--project-id') options.projectId = argv[++index];
    else if (item.startsWith('--project-id=')) options.projectId = item.slice(13);
    else throw new Error(`Unknown option: ${item}`);
  }
  if (options.dryRun === options.apply) {
    throw new Error('Choose exactly one of --dry-run or --apply.');
  }
  const environmentProject = process.env.GOOGLE_CLOUD_PROJECT;
  if (!options.projectId || !environmentProject || options.projectId !== environmentProject) {
    throw new Error('--project-id must match GOOGLE_CLOUD_PROJECT explicitly.');
  }
  return options;
}

async function forEachDocument(query, callback) {
  let cursor;
  do {
    let pageQuery = query.orderBy(FieldPath.documentId()).limit(PAGE_SIZE);
    if (cursor) pageQuery = pageQuery.startAfter(cursor);
    const page = await pageQuery.get();
    for (const document of page.docs) await callback(document);
    cursor = page.docs.length === PAGE_SIZE ? page.docs.at(-1) : null;
  } while (cursor);
}

function sourceQueries(db) {
  return [
    ['student profiles', db.collection('users')],
    ['student readiness', db.collection('studentDirectory')],
    ['team needs', db.collectionGroup('teamNeeds')],
    ['lecturer activities', db.collectionGroup('activities')],
    ['activity rosters', db.collectionGroup('roster')],
    ['activity members', db.collectionGroup('members')],
    ['lecturer invitations', db.collection('lecturerInvitations')],
    ['competitions', db.collection('competitions')],
  ];
}

async function main() {
  const options = argumentsFrom(process.argv.slice(2));
  initializeApp({ projectId: options.projectId });
  const db = getFirestore();
  const dryMetrics = {};
  const uniqueMemberHashes = new Set();
  const totals = { scanned: 0, applied: 0, skipped: 0 };

  for (const [label, query] of sourceQueries(db)) {
    let scannedForCollection = 0;
    await forEachDocument(query, async (document) => {
      const sourceKey = document.ref.path;
      const contribution = contributionFor(sourceKey, document.data());
      if (contribution === null) return;
      scannedForCollection += 1;
      totals.scanned += 1;
      const studentId = studentIdForSource(sourceKey);
      if (studentId) uniqueMemberHashes.add(hash(studentId));
      if (options.dryRun) {
        mergeCounts(dryMetrics, contribution);
        return;
      }
      const versionTime = document.updateTime?.toMillis() || Date.now();
      const versionHash = hash(JSON.stringify(contribution));
      const result = await applyAdminMetricEvent({
        db,
        eventId: `backfill:${hash(sourceKey)}:${versionTime}:${versionHash}`,
        sourceKey,
        before: null,
        after: document.data(),
        eventTime: versionTime,
      });
      if (result) totals.applied += 1;
      else totals.skipped += 1;
    });
    process.stdout.write(`${label}: ${scannedForCollection} records\n`);
  }

  if (options.dryRun) {
    dryMetrics.collaboration = {
      ...(dryMetrics.collaboration || {}),
      uniqueStudents: uniqueMemberHashes.size,
    };
    process.stdout.write(`Unique students: ${uniqueMemberHashes.size}\n`);
    process.stdout.write(`Sanitized category totals: ${JSON.stringify(dryMetrics)}\n`);
    process.stdout.write(`Dry run complete: ${totals.scanned} eligible records\n`);
  } else {
    const aggregateRef = db.collection('adminDashboardMetrics').doc('current');
    await db.runTransaction(async (transaction) => {
      const aggregate = await transaction.get(aggregateRef);
      if (aggregate.exists) return;
      transaction.create(aggregateRef, {
        schemaVersion: 1,
        metrics: {
          profiles: { total: 0, complete: 0, byProgram: {}, bySkill: {}, byInterest: {} },
          readiness: { active: 0, byActivityType: {} },
          collaboration: {
            teamNeeds: 0, lecturerActivities: 0, requestedPositions: 0,
            filledPositions: 0, uniqueStudents: 0,
          },
          invitations: { pending: 0, sent: 0, accepted: 0, rejected: 0 },
          competitions: { total: 0, byStatus: {}, byCategory: {} },
        },
        updatedAt: FieldValue.serverTimestamp(),
      });
    });
    process.stdout.write(
      `Backfill complete: scanned=${totals.scanned}, applied=${totals.applied}, skipped=${totals.skipped}\n`,
    );
  }
}

function mergeCounts(target, contribution) {
  for (const [key, value] of Object.entries(contribution)) {
    if (typeof value === 'number') target[key] = (target[key] || 0) + value;
    else if (value && typeof value === 'object') {
      target[key] ??= {};
      mergeCounts(target[key], value);
    }
  }
}

if (require.main === module) {
  main().catch((error) => {
    process.stderr.write(`Admin metrics backfill failed: ${error.message}\n`);
    process.exitCode = 1;
  });
}

module.exports = { argumentsFrom, forEachDocument, sourceQueries };
