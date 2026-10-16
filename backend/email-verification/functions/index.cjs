const {initializeApp} = require('firebase-admin/app');
const {getAuth} = require('firebase-admin/auth');
const {getFirestore} = require('firebase-admin/firestore');
const {onCall, HttpsError} = require('firebase-functions/v2/https');
const {defineSecret} = require('firebase-functions/params');
const nodemailer = require('nodemailer');
const {OtpService, OtpError} = require('./otp.cjs');
const {firestoreStore} = require('./store.cjs');

const app = initializeApp();
const auth = getAuth(app);
const db = getFirestore(app, 'temutim-otp');
const smtpSecret = defineSecret('TEMUTIM_SMTP');
const codeSecret = defineSecret('TEMUTIM_OTP_SECRET');
const settings = {region: 'asia-southeast1', minInstances: 0, maxInstances: 2, timeoutSeconds: 30,
  secrets: [smtpSecret, codeSecret]};

function service() {
  let smtp;
  try { smtp = JSON.parse(smtpSecret.value()); } catch (_) { throw new HttpsError('failed-precondition', 'Email service is not configured'); }
  const secret = Buffer.from(codeSecret.value(), 'base64');
  if (!smtp.host || !smtp.user || !smtp.pass || !smtp.from || ![465, 587].includes(smtp.port) || secret.length < 32) {
    throw new HttpsError('failed-precondition', 'Email service is not configured');
  }
  const transport = nodemailer.createTransport({host: smtp.host, port: smtp.port, secure: smtp.port === 465,
    requireTLS: smtp.port === 587, auth: {user: smtp.user, pass: smtp.pass},
    connectionTimeout: 8000, greetingTimeout: 8000, socketTimeout: 10000});
  return new OtpService({secret,
    store: firestoreStore(db),
    account: uid => auth.getUser(uid),
    createAction: async user => {
      const link = new URL(await auth.generateEmailVerificationLink(user.email));
      const code = link.searchParams.get('oobCode');
      const apiKey = link.searchParams.get('apiKey');
      if (!code || !apiKey) throw Error('Firebase email action missing');
      return JSON.stringify({code, apiKey});
    },
    applyAction: async (encryptedAction, user) => {
      const {code, apiKey} = JSON.parse(encryptedAction);
      const response = await fetch('https://identitytoolkit.googleapis.com/v1/accounts:update?key=' + encodeURIComponent(apiKey), {
        method: 'POST', headers: {'Content-Type': 'application/json'}, body: JSON.stringify({oobCode: code}), signal: AbortSignal.timeout(10000),
      });
      if (!response.ok) throw Error('Firebase did not accept the verification action');
      const result = await response.json();
      if ((result.email || '').toLowerCase() !== user.email) throw Error('Verification target changed');
    },
    mail: async ({to, code}) => {
      await transport.sendMail({from: smtp.from, to, subject: 'Kode verifikasi email TemuTim',
        text: `Kode verifikasi TemuTim kamu: ${code}\n\nKode berlaku selama 5 menit. Jangan bagikan kode ini. Jika kamu tidak meminta kode ini, abaikan email ini.`,
      });
    },
  });
}
async function handle(request, verify) {
  if (!request.auth?.uid) throw new HttpsError('unauthenticated', 'Sign in first');
  try {
    const otp = service();
    return verify ? await otp.verify(request.auth.uid, request.data?.code) : await otp.send(request.auth.uid);
  } catch (error) {
    if (error instanceof HttpsError) throw error;
    if (error instanceof OtpError) throw new HttpsError(error.code, error.message);
    // Do not log SMTP credentials, OTPs, Firebase action URLs, or email addresses.
    throw new HttpsError('unavailable', 'Email verification is temporarily unavailable');
  }
}
exports.sendEmailCode = onCall(settings, request => handle(request, false));
exports.verifyEmailCode = onCall(settings, request => handle(request, true));
