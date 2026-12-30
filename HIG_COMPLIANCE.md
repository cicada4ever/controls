# HIG Compliance — Single-Screen Redesign

Date: 2026-12-30

| Screen / element | HIG topic | System component | Design decision | Verification |
|---|---|---|---|---|
| Main controls screen | Toolbars, navigation bars, lists, layout | NavigationStack, List, SwiftUI toolbar, searchable | Single destination; settings leading, create trailing; no custom tab bar | SwiftUI API references checked; HIG page not read; visual review not run (◐) |
| Toolbar materials | Toolbars, materials | Native SwiftUI toolbar rendering | Let the OS provide Liquid Glass where supported; no manually drawn glass layer | Apple SwiftUI toolbar documentation checked via Context7; HIG page not read; OS/device appearance not inspected (◐) |
| Control rows | Buttons, accessibility | SwiftUI Button, ProgressView, context menu | Separate edit and run actions; 44pt run hit region; active execution has progress and status | Source-reviewed; not visually inspected or accessibility-tested (◐) |
| Control editor | Forms, sheets, buttons | Form, Picker, Toggle, one sheet route | One active editor presentation; require a name and at least one action; keep editor open if persistence fails | Source-reviewed; not built or UI-tested (◐) |
| Settings | Settings, sheets | NavigationStack, Form, Done toolbar action | Presented from leading toolbar item | Source-reviewed; not visually inspected (◐) |
| Introduction | Onboarding, typography, accessibility | ScrollView, safeAreaInset, system text styles | Appears on first launch and when marketing version or build number changes; fixed CTA remains reachable while content scrolls | Source-reviewed; Dynamic Type and landscape not run in Simulator (◐) |

## Platform boundary

Apple's RunSystemShortcutIntent documentation says to use it only with a Button in a widget. It does not provide an API for an app to enumerate or execute arbitrary user-created Shortcuts from its own UI. Controls does not claim this capability. Existing controls continue to execute Controls-owned App Intents.

## Verification

- Source/API review: completed.
- Build/test/workflow execution: intentionally not run.
- Simulator/device visual inspection, landscape and Dynamic Type review, and VoiceOver audit: not performed.
- Native toolbar materials are OS-provided. The project does not apply Liquid Glass to content rows or cards.
- HIG pages for the individual patterns were not opened during this revision; the rows above remain marked ◐.

## Rule counts

- Fully verified visual/HIG patterns: 0
- Source/API-reviewed but not visually or device-verified: 6
