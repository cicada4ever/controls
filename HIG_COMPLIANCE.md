# HIG Compliance — Single-Screen Redesign

| Screen / element | HIG topic | System component | Design decision | Verification |
|---|---|---|---|---|
| Main controls screen | Layout, navigation bars, toolbars, lists | NavigationStack, List, toolbar, searchable | Single destination; settings leading, create trailing | API references checked; visual/device review not run |
| Toolbar materials | Materials, toolbars | Native SwiftUI toolbar glass rendering | Uses system toolbar treatment; no hand-built glass | Verified against current SwiftUI docs via Context7 |
| Control rows | Buttons, accessibility | SwiftUI Button, 44pt row actions | Clear edit and run affordances; context menu is secondary | Not visually inspected |
| Settings | Sheets, settings | NavigationStack, Form, Done toolbar action | Presented from leading toolbar item | Not visually inspected |
| Introduction | Onboarding, typography, accessibility | SwiftUI layout, system text styles, material | Shown on first launch and when marketing version changes | Not visually inspected |

## Platform boundary

Apple's RunSystemShortcutIntent documentation says to use it only with a Button in a widget. It does not provide an API for an app to enumerate or execute arbitrary user-created Shortcuts from its own UI. Controls does not claim this capability. Existing controls continue to execute Controls-owned App Intents.

## Verification

- Source/API review: completed.
- Build/test/workflow execution: intentionally not run at user request.
- Simulator/device visual inspection, accessibility audit, landscape and Dynamic Type review: not performed.
- Liquid Glass is applied through native system toolbar behavior, not by adding glass to content cards or rows.
