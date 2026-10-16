const {randomInt, randomUUID, randomBytes, createHash, createHmac, timingSafeEqual, createCipheriv, createDecipheriv} = require('node:crypto');

class OtpError extends Error {
  constructor(code, message) { super(message); this.code = code; }
}
const fail = (code, message) => { throw new OtpError(code, message); };
const hash = value => createHash('sha256').update(value).digest('hex');
class OtpService {
  constructor({store, secret, account, createAction, applyAction, mail, now = Date.now, code = () => randomInt(1000000).toString().padStart(6, '0')}) {
    if (!Buffer.isBuffer(secret) || secret.length < 32) throw Error('OTP secret must contain at least 32 random bytes');
    Object.assign(this, {store, secret, account, createAction, applyAction, mail, now, code});
    this.key = createHash('sha256').update(secret).digest();
  }
  async user(uid) {
    if (!uid) fail('unauthenticated', 'Sign in first');
    const user = await this.account(uid);
    const email = (user.email || '').trim().toLowerCase();
    if (user.disabled || !/^[^\s@]+@upi\.edu$/.test(email)) fail('permission-denied', 'Campus account required');
    return {...user, email};
  }
  digest(record, code) { return createHmac('sha256', this.secret).update(JSON.stringify([record.uid, record.email, record.id, code])).digest('hex'); }
  encrypt(action) {
    const iv = randomBytes(12);
    const cipher = createCipheriv('aes-256-gcm', this.key, iv);
    const data = Buffer.concat([cipher.update(action, 'utf8'), cipher.final()]);
    return [iv, cipher.getAuthTag(), data].map(b => b.toString('base64')).join('.');
  }
  decrypt(value) {
    const [iv, tag, data] = value.split('.').map(part => Buffer.from(part, 'base64'));
    const decipher = createDecipheriv('aes-256-gcm', this.key, iv);
    decipher.setAuthTag(tag);
    return Buffer.concat([decipher.update(data), decipher.final()]).toString('utf8');
  }
  async send(uid) {
    const user = await this.user(uid);
    if (user.emailVerified) return {verified: true, retryAfterSeconds: 60};
    const now = this.now();
    const key = 'challenge-' + hash(user.email);
    const code = this.code();
    const id = randomUUID();
    const record = await this.store.transact(key, previous => {
      if (previous && now - previous.lastSentAt < 60000) fail('resource-exhausted', 'Wait before resending');
      if (previous?.status === 'verifying' && now - previous.verifyingAt < 30000) fail('aborted', 'Verification is running');
      const sameWindow = previous && now - previous.windowAt < 3600000;
      const sends = sameWindow ? previous.sends : 0;
      if (sends >= 5) fail('resource-exhausted', 'Hourly limit reached');
      const value = {uid, email: user.email, id, attempts: 0, status: 'sending', lastSentAt: now,
        expiresAt: now + 300000, deleteAfter: now + 7200000,
        windowAt: sameWindow ? previous.windowAt : now, sends: sends + 1};
      value.digest = this.digest(value, code);
      return {value, result: value};
    });
    try {
      await this.store.transact('daily-' + Math.floor(now / 86400000), previous => {
        const sends = previous?.sends || 0;
        if (sends >= 100) fail('resource-exhausted', 'Daily email limit reached');
        return {value: {sends: sends + 1, deleteAfter: (Math.floor(now / 86400000) + 2) * 86400000}, result: null};
      });
      const action = await this.createAction(user);
      await this.store.transact(key, current => {
        if (current?.id !== id) fail('aborted', 'Request replaced');
        return {value: {...current, action: this.encrypt(action), status: 'sent'}, result: null};
      });
      await this.mail({to: user.email, code});
      return {retryAfterSeconds: 60, expiresInSeconds: 300};
    } catch (error) {
      await this.store.transact(key, current => current?.id === id && current.status !== 'verified'
        ? {value: {...current, status: 'failed', action: null, digest: null}, result: null}
        : {result: null});
      if (error instanceof OtpError) throw error;
      fail('unavailable', 'Email could not be sent');
    }
  }
  async verify(uid, code) {
    if (typeof code !== 'string' || !/^\d{6}$/.test(code)) fail('invalid-argument', 'Six digits required');
    const user = await this.user(uid);
    if (user.emailVerified) return {verified: true};
    const key = 'challenge-' + hash(user.email);
    const now = this.now();
    const record = await this.store.transact(key, current => {
      if (!current || current.uid !== uid || current.email !== user.email || current.expiresAt <= now || !current.digest || !current.action) {
        fail('invalid-argument', 'Code invalid or expired');
      }
      if (current.attempts >= 5) fail('resource-exhausted', 'Attempt limit reached');
      if (current.status === 'verifying') fail('aborted', 'Verification is running');
      if (current.status !== 'sent') fail('invalid-argument', 'Code not available');
      const expected = Buffer.from(current.digest, 'hex');
      const actual = Buffer.from(this.digest(current, code), 'hex');
      if (expected.length !== actual.length || !timingSafeEqual(expected, actual)) {
        return {value: {...current, attempts: current.attempts + 1}, result: {incorrect: true}};
      }
      return {value: {...current, status: 'verifying', verifyingAt: now}, result: current};
    });
    if (record.incorrect) fail('invalid-argument', 'Code invalid or expired');
    try {
      await this.applyAction(this.decrypt(record.action), user);
    } catch (_) {
      await this.store.transact(key, current => current?.id === record.id
        ? {value: {...current, status: 'sent'}, result: null} : {result: null});
      fail('unavailable', 'Verification could not be completed');
    }
    await this.store.transact(key, current => current?.id === record.id
      ? {value: {...current, status: 'verified', action: null, digest: null}, result: null} : {result: null});
    return {verified: true};
  }
}
module.exports = {OtpService, OtpError};
