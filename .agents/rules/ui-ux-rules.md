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

# RTL vs LTR UX/UI Standards

All layouts must strictly support Arabic RTL and English LTR.

- **Header Back Button Placement:** Top-right corner in RTL (natural eye entry point); top-left corner in LTR.
- **Back Navigation Direction:** Back arrow MUST point to the right (`>` via `Icons.arrow_forward_ios_rounded`) in RTL; points to the left (`<` via `Icons.arrow_back_ios_new_rounded`) in LTR.
- **Unified Widget:** Always use `AppBackButton` for back navigation across all application screens. Never pass `flipInRtl: false` or build custom back buttons.
- **FAB Standard Placement:** Position tab FABs consistently right above the bottom navigation bar using `floatingActionButtonLocation: const AlwaysRightFloatFabLocation(offsetY: 70)`. Avoid arbitrary Stack offsets that push the button too high.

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

---

# Pull-to-Refresh & Feed Interaction (Facebook Style)

- Never use static refresh buttons in AppBars.
- Always wrap screen content with `AppPullToRefresh` to enable top-to-bottom drag refresh.
- Provide light haptic feedback on pull trigger.
- Keep pull-to-refresh active even on empty screens (`wrapWithScrollable: true`).

---

# Empty States & Zero-State Onboarding

- Never display dead-end empty states (e.g. plain text "No items available").
- Always use `AppEmptyState` with:
  1. A distinct glowing circular icon badge.
  2. Clear, welcoming guidance text.
  3. A prominent Call-To-Action button (e.g. "Create First Event", "Add Guest") that opens the creation flow directly.
  4. Pull-to-refresh enabled on the empty view.

