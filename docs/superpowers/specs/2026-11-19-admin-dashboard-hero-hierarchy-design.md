# Admin Dashboard Hero Hierarchy Design

## Intent

Make the red TemuTim surface identify the dashboard itself, while making competition management a secondary white action card.

## Approved layout

- Remove the standalone `AdminPageHeader` from the dashboard to avoid duplicate copy.
- Add a red warm-gradient card at the top containing `Dashboard kampus` and `Pantau kebutuhan kampus dan lanjutkan pekerjaan penting.`
- Place the white `Kelola peluang lomba kampus` card immediately below it.
- Keep the existing competition count/deadline copy and `Tambah lomba` action inside the white card.
- Give the white card a subtle border and shadow consistent with other dashboard surfaces.

## Approaches considered

- Selected: separate red dashboard identity card and white competition action card; this creates the clearest hierarchy.
- Rejected: keep the standalone header and only recolor the competition card; this leaves the red dashboard identity requested by the user unresolved.
- Rejected: combine dashboard identity and competition action in one red card; this mixes page context with a secondary task.

## Constraints

- Preserve the existing competition action behavior and real metrics.
- Reuse the existing TemuTim warm gradient artwork.
- Do not add dependencies or alter Supabase data flow.

