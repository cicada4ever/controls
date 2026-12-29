# HIG Compliance Report

| Screen / Element | HIG Page (Date) | System Component | Custom Parts & Why | Number Origins | Tags | Deviations |
|---|---|---|---|---|---|---|
| My Controls | `layout`, `lists-and-tables` (2026-12-29) | `NavigationStack`, `List`, `LazyVGrid`, `.searchable` | None | 44pt hit targets (HIG); 12pt/16pt spacing (design decision) | ✔ | None |
| Control Editor | `sheets`, `forms` (2026-12-29) | `Form`, `Picker`, `Toggle`, Cancel/Done `.toolbar` | None | System-defined | ✔ | None |
| SF Symbol Picker | `sf-symbols` (2026-12-29) | `ScrollView`, `LazyVGrid`, `Button` | None | 52pt tiles (design decision, ≥44pt HIG) | ✔ | None |
| Action Library | `lists-and-tables`, `searching` (2026-12-29) | `NavigationStack`, `List`, `.searchable` | None | System-defined | ✔ | None |
| Control Center Button/Toggle | `controls` (2026-12-29) | `ControlWidgetButton`, `ControlWidgetToggle` | None | System-managed Small/Medium/Large | ✔ | None |
| Settings | `settings`, `managing-notifications` (2026-12-29) | `Form`, `LabeledContent`, `ShareLink` | None | System-defined | ✔ | None |

## System Surfaces
- **Controls:** Native `ControlWidgetButton` and `ControlWidgetToggle` with `promptsForUserConfiguration()` and `controlWidgetActionHint(_:)`.
- **Notifications:** `timeSensitive` for user-started timers, `active` default for user-configured notifications; permission requested on user tap in Settings.

## Verification Summary
- Verified rules (`✔`): 6
- Unverified runtime items (`◐`): Confirm locked clipboard writes, Apple Music playback toggling, and SwiftData multi-process locking on a physical iPhone.
