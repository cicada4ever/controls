# Apple API Verification Register

**Project:** Controls  
**Checked:** 2026-12-31  
**Minimum deployment target:** iOS 27.0  
**Swift:** 6.0  
**SDK / Xcode:** Not verified in this session; no build or compiler invocation was run.

| API / behavior | Framework | Source checked | Verification | Project use / caveat |
|---|---|---|---|---|
| `ControlWidgetButton` | WidgetKit | https://developer.apple.com/documentation/widgetkit/controlwidgetbutton | [verified: apple-docs] | Stateless actions in the Controls extension. |
| `ControlWidgetToggle` | WidgetKit | https://developer.apple.com/documentation/widgetkit/controlwidgettoggle | [verified: apple-docs] | Two-state actions. Existing intents update persisted state and reload the Control Center control. |
| `AppIntentControlConfiguration` | WidgetKit | https://developer.apple.com/documentation/widgetkit/appintentcontrolconfiguration | [verified: apple-docs] | Configures selectable controls through App Intents. |
| `AppIntent.supportedModes` | AppIntents | https://developer.apple.com/documentation/appintents/appintent/supportedmodes | [verified: apple-docs] | Intents declare background support. The system treats this as a supported mode preference, not a guarantee. |
| `AppIntent.openAppWhenRun` deprecation | AppIntents | https://developer.apple.com/documentation/appintents/appintent/openappwhenrun | [verified: apple-docs] | Replaced with `supportedModes` across the Control Center and Shortcut intents modified in this branch. |
| `ModelContainer` automatic schema migration | SwiftData | https://developer.apple.com/documentation/swiftdata/modelcontainer | [verified: apple-docs] | SwiftData documents automatic migration when model schemas evolve. The new category field still needs verification against an existing on-device store. |
| Control placement | HIG / WidgetKit | https://developer.apple.com/design/human-interface-guidelines/controls and https://developer.apple.com/documentation/widgetkit/creating-controls-to-perform-actions-across-the-system | [verified: apple-docs] | Native controls can be placed in Control Center, Lock Screen, and the Action button. The app cannot restrict a ControlWidget to Control Center only. |
| App Group shared storage | Foundation / SwiftData | Existing project entitlements and App Group constants reviewed | [unverified: compiler] | User categories, action variables, counters, scratchpad and files depend on the existing App Group entitlement. |
| Cross-process profile locking | Darwin / POSIX | Local advisory lock file in the shared App Group | [unverified: compiler] | `flock` serializes profile read-modify-write transactions across the app and Control Center extension. No compiler or device-level concurrency verification was run. |
| Clipboard availability in an extension | UIKit | Not independently verified against the current SDK in this session | [unverified] | Classified Conditional because iOS pasteboard privacy behavior can affect background access. |
| UserNotifications delivery | UserNotifications | Existing notification bridge source reviewed; no device test | [unverified: runtime] | Timer and Shortcut bridge actions require notification authorization and are subject to system delivery behavior. |
| SHA-256 hashing | CryptoKit | https://developer.apple.com/documentation/cryptokit/hashfunction/hash(data:) | [verified: apple-docs] | Uses the documented `SHA256.hash(data:)` API to hash UTF-8 input locally; no network request or secret storage. |

## SF Symbols

Action metadata currently references these SF Symbols:

- `arrow.left.arrow.right`
- `arrow.up.arrow.down`
- `bell.badge.fill`
- `calendar`
- `circle.lefthalf.filled`
- `clipboard`
- `clock.fill`
- `command`
- `curlybraces`
- `dice.fill`
- `die.face.5`
- `doc.badge.plus`
- `doc.on.clipboard`
- `doc.text`
- `envelope`
- `function`
- `iphone.radiowaves.left.and.right`
- `line.3.horizontal.decrease`
- `link`
- `list.bullet`
- `magnifyingglass`
- `network`
- `note.text`
- `number`
- `percent`
- `playpause.fill`
- `plus.circle`
- `plus.forwardslash.minus`
- `stop.circle`
- `switch.2`
- `text.alignleft`
- `textformat`
- `textformat.abc`
- `thermometer`
- `timer`
- `trash`

**Availability:** names were checked for consistency against the repository's SF Symbol usage and curated-symbol list, but exact availability was not checked in the current Xcode 27 SDK or SF Symbols app. Treat symbol availability as unverified until compiler/device inspection.

## Entitlements and capabilities

| Capability / key | Why required | Targets | Verified |
|---|---|---|---|
| App Group entitlement | Shares SwiftData store, UserDefaults, and files between app and Control Center extension | App + ControlsExtension | Existing entitlements were read; provisioning/device availability not tested. |
| User Notifications | Timer completion and Shortcut notification trigger | App + Control Center execution | Runtime authorization not tested. |
| Media playback commands | Play/Pause media action | App + ControlsExtension | Active media session behavior not tested. |

## Unverified assumptions

- The added non-optional SwiftData `collectionName` field will migrate the existing app-group store automatically. Apple documents automatic migrations, but no existing store was opened and migrated here.
- Background Control Center actions remain subject to system execution policy and may fail when a required permission, media session, notification authorization, or app group is unavailable.
- The listed new SF Symbols exist in the specific Xcode 27 SDK. Symbol availability was not compiler-verified.
- The 57 registered actions represent this implementation tranche only; the remaining ideas in the supplied 450-action blueprint are not yet implemented.

## Compiler and runtime evidence

- Build command: not run (per request).
- Unit tests: added, not run.
- GitHub Actions: not run.
- Simulator/device: not used.
- Date: 2026-12-31.
