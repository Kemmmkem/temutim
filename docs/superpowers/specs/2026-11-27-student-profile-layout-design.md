# Student Profile Layout Design

## Intent

Give the student profile more usable vertical space on mobile and remove the awkward white block above the navigation.

## Chosen approach

- Keep the invitation icon in the profile header.
- Hide the floating invitation shortcut on the Profile page only.
- Let `StudentNavigation` use its normal compact height when the floating shortcut is hidden.
- Move the Edit profile button from the fixed footer into the end of the profile's scrollable content.

## Alternatives considered

- Keep the floating invitation shortcut and remove the header icon. Rejected because the header icon is less intrusive and sits beside Settings.
- Keep both invitation shortcuts. Rejected because they duplicate one action and consume mobile screen space.

## Constraints

- Other student tabs keep their floating invitation shortcut and badge.
- Editing behavior and navigation callbacks do not change.
- Lecturer and admin profile layouts are untouched.

