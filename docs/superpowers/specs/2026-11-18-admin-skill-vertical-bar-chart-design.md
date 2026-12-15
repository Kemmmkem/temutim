# Admin Skill Horizontal Bar Chart Design

## Intent

Replace the text-only skill priority list with a compact horizontal bar chart so campus administrators can see which skills appear most often in student profiles.

## Approved direction

- Keep the existing white dashboard card, title, and supporting copy.
- Render each top skill as one horizontal stacked bar with its label on the left.
- Use the TemuTim warm red gradient for each bar.
- Show the student count at the right edge of each row.
- Use one shared scale based on the largest profile count so bar lengths are comparable.
- Preserve readable labels on narrow mobile screens and expose chart values through text/semantics rather than color alone.

## Constraints

- Use Flutter SDK widgets only; add no chart dependency.
- Consume `AdminProfileMetrics.bySkill` through `AdminDashboardOverview.profileSkillCounts`.
- Include every skill in the TemuTim profile catalog, including skills with a zero count.
- Do not alter dashboard metrics or Supabase integration.
- Keep the component compact and consistent with the existing TemuTim design system.

## Approaches considered

1. Single horizontal bars: selected because they match the supplied reference and compare profile counts directly.
2. Stacked horizontal bars: rejected because the user chose profile counts rather than demand versus readiness.
3. Vertical bars: rejected after the user clarified the intended orientation with a reference image.

