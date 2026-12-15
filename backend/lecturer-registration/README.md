# Daftar dosen — TemuTim

User requested real lecturer self-registration, not an administrator-created
test account. Required fields: full name, NIP (18 digits), @upi.edu email,
password (minimum 8 characters). Existing student signup remains unchanged.

Entry points:
- Mulai → Dosen opens signup.
- Masuk → Dosen opens login, with Belum punya akun? Daftar.
- Signup offers Sudah punya akun? Masuk.
- Email verification remains the working Firebase link flow. After verification,
  lecturers go directly to lecturer Home. They never enter the student-profile
  form. Already verified lecturer login opens Home automatically.

Firebase Auth owns credentials and email verification. Private Firestore
`lecturerAccounts/{uid}` stores only schemaVersion, role=dosen, fullName, nip,
email and createdAt. The identity is loaded on subsequent login/restore and
verification refresh. NIP appears only in the owner's faculty profile sheet.
The document records self-registration; it is not an independent employment
or NIP verification and does not assign administrator privileges/custom claims.

If Auth succeeds but Firestore enrollment fails, the app signs out and reports
incomplete enrollment. A retry reauthenticates the same email/password and
completes the idempotent transaction. No account is deleted or silently created
twice. Existing saved student profiles cannot enroll as lecturers; the app
directs those users to student login. Existing verified students and trusted
faculty claims continue working during rules rollout.

`firestore.rules` merges existing profile/team-need rules and the private
lecturer-registration block. No listing, arbitrary fields, updates, deletes,
other-user NIP access or custom administrator role is permitted. The user
reported publishing these rules on 2026-10-16; the tool could not independently
inspect the authenticated console because browser initialization failed.

Validation: 169 Flutter tests passed, flutter analyze clean, local Firestore
emulator 19 new account checks plus 33 existing team-rule checks passed.
Focused code review completed after fixing compatibility and conflict messages.
Build from lib/main.dart succeeded. Native form QA result recorded separately.
No real lecturer account or email was created/sent by the agent.

Current faculty activities remain examples from screen20. This registration
change does not activate real matching, activity persistence or invitations.
