    // Private team needs; one active need per owner and example competition.
    // This does not grant invitations, membership edits, or public access.
    function teamValid(d, competitionId) {
      return d.keys().hasAll(['schemaVersion','competitionId','name','creatorRole','additionalMembers','neededSkills','revision','createdAt','updatedAt'])
        && d.keys().hasOnly(['schemaVersion','competitionId','name','creatorRole','additionalMembers','neededSkills','revision','createdAt','updatedAt'])
        && d.schemaVersion == 1 && d.competitionId == competitionId
        && d.name is string && d.name.size() > 0 && d.name.size() <= 60
        && d.name.matches('.*[^ ].*')
        && d.additionalMembers is int && d.revision is int && d.revision >= 1
        && d.neededSkills is list && d.neededSkills.size() >= 1 && d.neededSkills.size() <= 10
        && d.neededSkills.toSet().size() == d.neededSkills.size()
        && d.neededSkills.toSet().hasOnly(['Riset','Analisis bisnis','Pitching','Desain','Desain UI/UX','Desain grafis','Pemrograman','Frontend','Backend','Pengembangan mobile','Analisis data','Visualisasi data','Statistika','Penulisan','Kajian literatur','Metodologi penelitian','Presentasi','Public speaking','Prototyping','Manajemen proyek','Keuangan','Pemasaran','Copywriting','Editing video','Dokumentasi','Bahasa Inggris'])
        && ((competitionId == 'Business'
          && d.creatorRole in ['Riset & analisis','Strategi bisnis','Pitching']
          && d.additionalMembers >= 2 && d.additionalMembers <= 4
          )
        || (competitionId == 'Tech'
          && d.creatorRole in ['Riset pengguna','Desain UI/UX','Pemrograman']
          && d.additionalMembers >= 2 && d.additionalMembers <= 3
          )
        || (competitionId == 'Research'
          && d.creatorRole in ['Kajian literatur','Analisis & penulisan','Presentasi']
          && d.additionalMembers >= 1 && d.additionalMembers <= 2
          ))
        && d.createdAt is timestamp && d.updatedAt == request.time;
    }
    match /users/{uid}/teamNeeds/{competitionId} {
      allow get, list: if owner(uid);
      allow create: if owner(uid) && teamValid(request.resource.data, competitionId)
        && request.resource.data.revision == 1
        && request.resource.data.createdAt == request.time;
      allow update: if owner(uid) && teamValid(request.resource.data, competitionId)
        && request.resource.data.createdAt == resource.data.createdAt
        && request.resource.data.revision == resource.data.revision + 1;
      allow delete: if false;
    }

