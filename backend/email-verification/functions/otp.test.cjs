const test = require('node:test');
const assert = require('node:assert/strict');
const {OtpService, OtpError} = require('./otp.cjs');
const {firestoreStore} = require('./store.cjs');

class MemoryStore {
  constructor() { this.docs = new Map(); this.tail = Promise.resolve(); }
  transact(key, fn) {
    const work = this.tail.then(() => {
      const previous = structuredClone(this.docs.get(key));
      const {value, result} = fn(previous);
      if (value !== undefined) this.docs.set(key, structuredClone(value));
      return result;
    });
    this.tail = work.catch(() => {});
    return work;
  }
}
function setup() {
  const state = {time: 100000, mails: [], applied: [], verified: false, failMail: false};
  const store = new MemoryStore();
  let count = 0;
  const service = new OtpService({store, secret: Buffer.alloc(32, 3), now: () => state.time,
    code: () => (++count).toString().padStart(6, '0'),
    account: async uid => ({uid, email: 'nadia@upi.edu', emailVerified: state.verified}),
    createAction: async () => 'opaque-firebase-action',
    applyAction: async action => { assert.equal(action, 'opaque-firebase-action'); state.applied.push(action); state.verified = true; },
    mail: async message => { if (state.failMail) throw Error('SMTP offline'); state.mails.push(message); },
  });
  return {service, state, store};
}
test('kode hanya dikirim ke alamat akun dan tidak tersimpan mentah', async () => {
  const {service, state, store} = setup();
  await service.send('user-a');
  assert.equal(state.mails[0].to, 'nadia@upi.edu');
  assert.match(state.mails[0].code, /^\d{6}$/);
  const data = JSON.stringify([...store.docs.values()]);
  assert.ok(!data.includes('opaque-firebase-action'));
  assert.ok(!data.includes('"code"'));
  assert.ok(!data.includes(state.mails[0].code));
});
test('kode benar menerapkan verifikasi Firebase satu kali', async () => {
  const {service, state} = setup();
  await service.send('user-a');
  assert.deepEqual(await service.verify('user-a', state.mails[0].code), {verified: true});
  await service.verify('user-a', state.mails[0].code);
  assert.equal(state.applied.length, 1);
});
test('kode salah dibatasi lima percobaan dan tidak memverifikasi akun', async () => {
  const {service, state} = setup();
  await service.send('user-a');
  for (let i = 0; i < 5; i++) await assert.rejects(service.verify('user-a', '999999'), OtpError);
  await assert.rejects(service.verify('user-a', state.mails[0].code), e => e.code === 'resource-exhausted');
  assert.equal(state.applied.length, 0);
});
test('kode kedaluwarsa ditolak', async () => {
  const {service, state} = setup();
  await service.send('user-a'); state.time += 300001;
  await assert.rejects(service.verify('user-a', state.mails[0].code), e => e.code === 'invalid-argument');
});
test('dua permintaan kirim bersamaan menghasilkan satu email', async () => {
  const {service, state} = setup();
  const results = await Promise.allSettled([service.send('user-a'), service.send('user-a')]);
  assert.equal(results.filter(r => r.status === 'fulfilled').length, 1);
  assert.equal(state.mails.length, 1);
});
test('kode sebelumnya tidak berlaku setelah kirim ulang', async () => {
  const {service, state} = setup();
  await service.send('user-a'); const old = state.mails[0].code;
  state.time += 60001; await service.send('user-a');
  await assert.rejects(service.verify('user-a', old));
  await service.verify('user-a', state.mails[1].code);
  assert.equal(state.applied.length, 1);
});
test('kode tidak dapat dipakai oleh UID lain', async () => {
  const {service, state} = setup();
  await service.send('user-a');
  await assert.rejects(service.verify('user-b', state.mails[0].code), e => e.code === 'invalid-argument');
  assert.equal(state.applied.length, 0);
});
test('gagal kirim tidak menyatakan email terkirim dan kode tidak dapat dipakai', async () => {
  const {service, state} = setup();
  state.failMail = true;
  await assert.rejects(service.send('user-a'), e => e.code === 'unavailable');
  await assert.rejects(service.verify('user-a', '000001'));
  assert.equal(state.applied.length, 0);
});
test('verifikasi bersamaan menerapkan action code sekali', async () => {
  const {service, state} = setup();
  await service.send('user-a');
  await Promise.allSettled([service.verify('user-a', state.mails[0].code), service.verify('user-a', state.mails[0].code)]);
  assert.equal(state.applied.length, 1);
});
test('data tantangan memiliki waktu retensi yang tidak memotong pembatasan satu jam', async () => {
  const {service, state, store} = setup();
  await service.send('user-a');
  for (const record of store.docs.values()) assert.ok(record.deleteAfter >= state.time + 3600000);
});
test('adapter Firestore membaca Timestamp dan menulis tipe Date untuk TTL', async () => {
  let written;
  const db = {collection: () => ({doc: key => key}), runTransaction: action => action({
    get: async () => ({exists: true, data: () => ({sends: 1, deleteAfter: {toMillis: () => 7200000}})}),
    set: (_, value) => { written = value; },
  })};
  const store = firestoreStore(db);
  await store.transact('key', previous => {
    assert.equal(previous.deleteAfter, 7200000);
    return {value: {...previous, sends: 2}, result: null};
  });
  assert.ok(written.deleteAfter instanceof Date);
  assert.equal(written.deleteAfter.getTime(), 7200000);
});
