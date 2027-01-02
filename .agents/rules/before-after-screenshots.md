---
trigger: always_on
description: "Mandatory visual verification rule: always capture Before and After screenshots for every UI change and present them for comparison."
---

# Mandatory Before & After Screenshots

For every task, phase, or modification that changes the UI, colors, icons,
layout, typography, navigation, dialogs, bottom sheets, or visual state:

1. **Capture BEFORE screenshots first** — before modifying UI code, capture
   screenshots of all screens, dialogs, and states that will be affected
   (in the relevant themes — Light and/or Dark — and Arabic RTL locale).
2. **Capture AFTER screenshots after implementation** — once changes are
   complete and verified, capture the exact same screens, states, and
   viewport dimensions as the BEFORE set.
3. **Present side-by-side comparison** — save screenshots in the conversation
   artifact directory and present a clear Before vs. After comparison
   (using a markdown artifact with carousels or paired tables) so the user
   can visually inspect every change before approving or moving to the next
   phase.
4. **Never skip visual proof for UI work** — if a live simulator or device is
   unavailable, render high-resolution Flutter widget screenshots with real
   project fonts (`IBMPlexSansArabic` and `MaterialIcons`) loaded at mobile
   viewport resolution (`390x844 @ 2x`).
5. **Keep the repository clean** — do not leave temporary screenshot capture
   scripts or generated PNG files committed inside the repository; store
   screenshots in the conversation artifact directory unless explicitly asked
   to save them in the project.
