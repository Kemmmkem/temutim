# TemuTim Web App Icon Design

## Intent

Replace Flutter's default web/PWA icon with the approved TemuTim graduation-robot portrait so browser tabs and installed shortcuts use TemuTim branding.

## Constraints

- Use the approved front-facing robot artwork without text.
- Preserve a square master and generate 192 px and 512 px web icons.
- Use the same artwork for regular and maskable icons; the approved composition already keeps the character inside the safe area.
- Update the manifest name, description, and TemuTim red theme colors.
- Do not change Android launcher icons in this task.

## Approach

Use one approved square master as the source for every web icon size. This avoids inconsistent artwork between the favicon, browser shortcut, and installed PWA while retaining Flutter's standard web asset paths.
