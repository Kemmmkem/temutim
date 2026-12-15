# Admin Lecturer Dashboard Design

## Intent

Make the Dosen view in Laporan kampus decision-oriented and visually consistent with the existing Mahasiswa dashboard.

## Content

- Lecturer participation: active lecturers compared with total lecturer profiles.
- Activity development: total activities plus a six-month trend.
- Activity types: pie chart for Karya ilmiah versus Pengabdian.
- Student involvement: unique students and filled versus requested positions.

## Visual rules

- Use the existing white TemuTim cards, pink outline, soft shadow, spacing, typography, and red/yellow chart palette.
- Keep the view compact; remove the unsupported lecturer-expertise placeholder.
- Never infer active lecturers or historical trend in Flutter. Both must come from aggregate Supabase metrics.

