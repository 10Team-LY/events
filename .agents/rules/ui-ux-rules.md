# GuestFlow Mobile — UI/UX Rules

## Product Personality

GuestFlow should feel:

- Premium
- Elegant
- Modern
- Professional
- Fast
- Trustworthy
- Simple

Avoid generic CRUD-app appearance.

---

# UX Priority

The Gate Staff experience prioritizes:

1. Speed
2. Visibility
3. Simplicity
4. Reliability
5. Error prevention

The Organizer experience prioritizes:

1. Overview
2. Productivity
3. Discoverability
4. Data clarity
5. Consistency

---

# Gate Staff

The scanner must be the primary action.

The user should be able to:

Open event
→ Scan
→ Receive result

with minimal interaction.

---

# Touch Targets

Interactive controls must be comfortably usable on mobile.

Do not create tiny buttons or densely packed controls.

---

# States

Every important screen must consider:

- Loading
- Success
- Empty
- Error
- Offline
- Syncing

---

# Feedback

Critical actions should provide appropriate:

- Visual feedback
- Haptic feedback where appropriate
- Audio feedback where appropriate

Especially:

- Valid ticket
- Invalid ticket
- Already checked-in ticket
- Sync success
- Sync failure

---

# Design System

Use centralized:

- Colors
- Typography
- Spacing
- Radius
- Elevation
- Icons
- Buttons
- Inputs
- Cards
- Dialogs
- Status indicators

Do not create random styles per screen.

---

# Responsive Design

The application must work across:

- Small phones
- Large phones
- Tablets where applicable

Avoid hardcoded screen dimensions.

---

# Accessibility

Support:

- readable typography
- adequate contrast
- semantic labels
- scalable text
- meaningful error messages

---

# Arabic

All layouts must support RTL.

Do not assume left/right positioning.

Use logical alignment and direction-aware widgets.

---

# Animation

Animations should communicate:

- state change
- progress
- success
- error
- navigation

Avoid decorative animation that slows down critical workflows.

The QR scanner must prioritize performance over animation.
