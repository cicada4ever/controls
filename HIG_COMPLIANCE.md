# HIG Compliance — Liquid Glass redesign

Date: 2026-12-30

| Screen / element | HIG topic | System component | Design decision | Verification |
|---|---|---|---|---|
| Root navigation | Tab bars, navigation | SwiftUI `Tab`, `TabView(selection:)`, `tabBarMinimizeBehavior`, `sidebarAdaptable` | Floating Liquid Glass tab bar that minimizes on scroll and adapts to a sidebar on iPad; no custom tab bar drawing | Apple SwiftUI tab documentation checked; not built or visually inspected (◐) |
| Controls screen | Toolbars, lists, layout, buttons | `NavigationStack`, toolbar, `searchable`, `GlassEffectContainer`, `glassEffect`, `.buttonStyle(.glass)` | Pinned controls are the primary interactive glass layer and morph inside one container; content rows use system material; separate edit and run actions keep 44pt hit regions | Source/API reviewed; not visually or accessibility-tested (◐) |
| Shortcuts screen | Lists, buttons, status | `ScrollView`, `ContentUnavailableView`, `glassEffect`, `.glassProminent` | Live profile preview shows compact/regular/detailed density with real Liquid Glass; profiles expose state, token, run/stop, edit, setup guide, reset, duplicate, and delete | Source/API reviewed; not built or run against a Shortcuts automation (◐) |
| Control Center controls | Controls, refinements, privacy | `ControlWidgetButton`, `ControlWidgetToggle`, `controlWidgetStatus`, `controlWidgetActionHint`, template `tint`, template `privacySensitive` | Value providers read App Group state; templates adapt symbol/tint/status to live state at the tile sizes Control Center renders; authentication-required profiles redact state | Apple WidgetKit refinement documentation checked; not device-verified (◐) |
| Shortcut Launcher widget | Widgets, buttons | `RunSystemShortcutIntent`, `SystemShortcut.displayRepresentation` | Direct chosen-shortcut execution is used only in a widget `Button`, exactly as Apple documents; profile mode shows live bridge state | Apple App Intents documentation checked; not device-verified (◐) |
| Control editor | Forms, pickers, sheets | `Form`, `Picker`, `Toggle`, glass symbol chips, live glass preview | Name and at least one action are required; tint and symbols update a Liquid Glass preview; persistence failure restores the original snapshot and keeps the editor open | Source-reviewed; not built or UI-tested (◐) |
| Action library | Lists, search | `searchable`, system materials, glass icon chips | Informational cards group actions by category and surface background support and limitations without implying unsupported execution | Source-reviewed; not visually inspected (◐) |
| Settings | Settings, sheets | `NavigationStack`, `Form`, `ShareLink`, glass buttons | Shows version, Control Center reload, Shortcuts bridge counts, setup guide, notification permission, and saved files | Source-reviewed; not visually inspected (◐) |
| Introduction | Onboarding, typography | `ScrollView`, `GlassEffectContainer`, `glassEffectTransition(.materialize)`, prominent glass CTA in `safeAreaInset` | Appears on first launch and version/build changes; fixed CTA stays reachable while content scrolls | Source-reviewed; Dynamic Type, landscape, and Reduce Transparency not run in Simulator (◐) |

## Liquid Glass approach

- Standard SwiftUI components that the system renders in Liquid Glass are used directly (tab bar, toolbars, lists/forms, sheets, search fields).
- Custom interactive surfaces use Apple's `Glass` material through `glassEffect(_:in:)`, grouped in `GlassEffectContainer` with `glassEffectID` and `glassEffectTransition` where shapes morph.
- Buttons that represent primary actions use the system `.glass` and `.glassProminent` button styles.
- Informational cards use system materials rather than glass, following Apple's guidance to reserve Liquid Glass for the interactive layer. No fake glass, custom blur, or third-party material is drawn.
- System materials adapt to Reduce Transparency and accessibility settings provided by iOS.

## Platform boundary

Apple's `RunSystemShortcutIntent` documentation says to use it only to initialize a `Button` in a widget. It does not provide an API for an app to enumerate or directly execute arbitrary user-created Shortcuts from Control Center, and there is no app-controlled API to force a specific Control Center tile size — people resize controls in Control Center. Controls therefore:

- runs a person-chosen Apple Shortcut directly from the Home Screen widget button using official `RunSystemShortcutIntent`;
- runs Control Center profiles through an official App Intent → token notification → the person's own Shortcuts notification automation → Controls' `Set Shortcut Control State` callback, with `openAppWhenRun = false` throughout;
- adapts each profile's symbol, tint, and value text to live state and to the density the person selects, while Control Center supplies the actual small/medium/large tile size.

Controls never reads a shortcut's internal actions or parameters.

## Verification

- Source/API review against Apple Developer Documentation: completed for Liquid Glass, tabs, `glassEffect` shapes, ControlWidget templates/refinements, and `RunSystemShortcutIntent`/`SystemShortcut`.
- Build/test/workflow execution: intentionally not run, per the project instruction not to run builds.
- Simulator/device visual inspection, landscape and Dynamic Type review, VoiceOver audit, locked-state Control Center behavior, and a real Shortcuts automation round trip: not performed.

## Rule counts

- Fully verified visual/HIG patterns: 0
- Source/API-reviewed but not visually or device-verified: 9
