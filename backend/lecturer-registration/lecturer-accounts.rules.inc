    // Self-registration, not an administrator/employment-verification claim.
    function accountOwner(uid) {
      return request.auth != null && request.auth.uid == uid
        && request.auth.token.email is string
        && request.auth.token.email.matches('^[^ @]+@upi[.]edu$');
    }
    function lecturerAccountValid(d) {
      return d.keys().hasAll(['schemaVersion','role','fullName','nip','email','createdAt'])
        && d.keys().hasOnly(['schemaVersion','role','fullName','nip','email','createdAt'])
        && d.schemaVersion == 1 && d.role == 'dosen'
        && d.fullName is string && d.fullName.size() > 0 && d.fullName.size() <= 100
        && d.fullName.matches('.*[^ ].*')
        && d.nip is string && d.nip.matches('^[0-9]{18}$')
        && d.email == request.auth.token.email
        && d.createdAt == request.time;
    }
    match /lecturerAccounts/{uid} {
      allow get: if accountOwner(uid);
      allow create: if accountOwner(uid) && lecturerAccountValid(request.resource.data)
        && !exists(/databases/$(database)/documents/users/$(uid));
      allow list, update, delete: if false;
    }
