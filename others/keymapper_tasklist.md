# FPS KeyMapper — Master Task List
**Efficiency & Integrity-Oriented Work Breakdown**  
Version: 1.0 | April 2026

---

## How to Read This Document

- **Priority:** `P0` = Blocker (nothing works without this) → `P3` = Polish / Nice-to-have  
- **Effort:** S = ~2h | M = ~4h | L = ~1d | XL = ~2d  
- **Depends:** Task IDs that must be completed first  
- **Integrity Tag:** `[DATA]` = affects persistence | `[NATIVE]` = affects touch injection | `[PERM]` = permission-critical | `[IPC]` = Flutter↔Native bridge

---

## Phase 0 — Project Foundation
> Goal: Compilable skeleton. All layers connected. CI baseline.

| ID | Task | Priority | Effort | Status | Depends | Integrity Tag | Notes |
|----|------|----------|--------|--------|---------|---------------|-------|
| F-001 | Initialize Flutter project with Android target; set `minSdk 26`, `targetSdk 34` | P0 | S | ✓ | — | | |
| F-002 | Configure `android/app/build.gradle`: enable Kotlin, set applicationId, version | P0 | S | ✓ | F-001 | | |
| F-003 | Add all required permissions to `AndroidManifest.xml` (`SYSTEM_ALERT_WINDOW`, `BIND_ACCESSIBILITY_SERVICE`, `FOREGROUND_SERVICE`, `RECEIVE_BOOT_COMPLETED`) | P0 | S | ✓ | F-001 | [PERM] | Missing any = silent runtime failure |
| F-004 | Add `pubspec.yaml` dependencies: `shared_preferences`, `provider`, `permission_handler`, `flutter_overlay_window`, `image_picker`, `uuid`, `path_provider` | P0 | S | ✓ | F-001 | | |
| F-005 | Create base directory structure: `lib/models/`, `lib/screens/`, `lib/services/`, `lib/widgets/`, `lib/utils/` | P0 | S | ✓ | F-001 | | |
| F-006 | Create `KeyMapping` model with full fields + `toJson()` / `fromJson()` | P0 | M | ✓ | F-005 | [DATA] | All persistence depends on this |
| F-007 | Create `GameProfile` model with `copyWith()` + `toJson()` / `fromJson()` | P0 | M | ✓ | F-006 | [DATA] | |
| F-008 | Write unit tests for `KeyMapping` serialization round-trip (all ActionTypes) | P0 | M | ✓ | F-006 | [DATA] | Catches field drift early |
| F-009 | Write unit tests for `GameProfile` serialization round-trip | P0 | S | ✓ | F-007 | [DATA] | |
| F-010 | Declare `KeyMapperAccessibilityService` stub in Kotlin + register in `AndroidManifest.xml` | P0 | S | ✓ | F-002 | [NATIVE] [PERM] | Unregistered = system won't list it |
| F-011 | Create `res/xml/accessibility_service_config.xml` with `canPerformGestures`, `canRequestFilterKeyEvents`, `flagRequestFilterKeyEvents` | P0 | S | ✓ | F-010 | [NATIVE] | Wrong flags = no key events |
| F-012 | Create `MethodChannel` stub in `MainActivity.kt` and `AccessibilityBridge` in Dart | P0 | M | ✓ | F-010 | [IPC] | Establish bridge contract early |
| F-013 | Set up `flutter_lints` + custom analysis options; enforce `prefer_const_constructors` | P1 | S | ✓ | F-001 | | |
| F-014 | Set up GitHub Actions (or local) CI: `flutter analyze`, `flutter test` on every push | P1 | M | ✓ | F-013 | | |

---

## Phase 1 — Data Layer & Persistence
> Goal: Profiles and mappings reliably save, load, and survive process death.

| ID | Task | Priority | Effort | Status | Depends | Integrity Tag | Notes |
|----|------|----------|--------|--------|---------|---------------|-------|
| D-001 | Implement `ProfileRepository.loadAll()` from `SharedPreferences` | P0 | S | ✓ | F-007 | [DATA] | |
| D-002 | Implement `ProfileRepository.saveAll()` with atomic write pattern (write to temp key → verify → rename) | P0 | M | ✓ | D-001 | [DATA] | Prevents corruption on force-kill mid-write |
| D-003 | Implement `ProfileRepository.backup()` — save last-known-good state to a secondary key | P1 | S | ✓ | D-002 | [DATA] | Recovery from bad writes |
| D-004 | Implement `ProfileRepository.restore()` — load from backup if primary is corrupt/missing | P1 | S | ✓ | D-003 | [DATA] | |
| D-005 | Implement `ProfileRepository.exportToJson(profile)` → writes `.json` to external Downloads dir | P1 | M | ✓ | F-007 | [DATA] | |
| D-006 | Implement `ProfileRepository.importFromJson(filePath)` → validates schema before applying | P1 | M | ✓ | D-005 | [DATA] | Sanitize all fields; reject unknown keys |
| D-007 | Implement JSON schema validator for imported profiles (check required fields, value ranges) | P1 | M | ✓ | D-006 | [DATA] | Block malformed imports |
| D-008 | Implement `ProfileNotifier` (Provider/Riverpod) — exposes profile list, CRUD ops, active profile | P0 | L | ✓ | D-002 | | Central state; all screens depend on this |
| D-009 | Write integration tests: create → save → kill app → reload → verify data intact | P0 | M | ✓ | D-008 | [DATA] | |
| D-010 | Write integration tests: export → clear data → import → verify identical | P1 | M | ✓ | D-006 | [DATA] | |

---

## Phase 2 — Native Android: AccessibilityService
> Goal: Keys are captured; touch events are injected correctly for all 5 action types.

| ID | Task | Priority | Effort | Status | Depends | Integrity Tag | Notes |
|----|------|----------|--------|--------|---------|---------------|-------|
| N-001 | Implement `onServiceConnected()`: store singleton `instance`, apply last-saved config | P0 | S | ✓ | F-010 | [NATIVE] | |
| N-002 | Implement `onKeyEvent()`: look up keyCode in configs list, consume event (`return true`) | P0 | M | ✓ | N-001 | [NATIVE] | Must return false for unmapped keys |
| N-003 | Implement Tap injection: `dispatchGesture()` with 50 ms single `StrokeDescription` | P0 | S | ✓ | N-002 | [NATIVE] | |
| N-004 | Implement Hold injection: Kotlin `CoroutineScope` + `delay(holdIntervalMs)` loop; cancel on ACTION_UP | P0 | M | ✓ | N-002 | [NATIVE] | Scope must be cancelled in `onDestroy()` |
| N-005 | Implement Joystick injection: maintain `pressedJoystickKeys: MutableSet<Int>`; recompute vector sum on any joystick key down/up | P0 | L | ✓ | N-002 | [NATIVE] | Most complex; test all 8 directions + diagonals |
| N-006 | Implement Swipe injection: `Path.moveTo → lineTo` with configurable duration | P0 | S | ✓ | N-002 | [NATIVE] | |
| N-007 | Implement Mouse Move injection: receive `(dx, dy)` via `EventChannel`; dispatch 16 ms swipe from aimCenter | P0 | M | ✓ | N-002 | [NATIVE] | Requires mouse delta source (see N-013) |
| N-008 | Implement `MethodChannel` handler for `setMappings`: deserialize payload into `List<KeyMappingConfig>` | P0 | M | ✓ | F-012 | [IPC] [NATIVE] | |
| N-009 | Implement `MethodChannel` handler for `setActive`: toggle interception flag | P0 | S | ✓ | N-008 | [IPC] | |
| N-010 | Implement `MethodChannel` handler for `setJoystickConfig` | P0 | S | ✓ | N-008 | [IPC] | |
| N-011 | Implement `MethodChannel` handler for `setMouseConfig` | P0 | S | ✓ | N-008 | [IPC] | |
| N-012 | Implement `MethodChannel` handler for `checkPermissions` → returns overlay + a11y grant status | P0 | S | ✓ | F-012 | [IPC] [PERM] | |
| N-013 | Implement raw mouse delta capture: intercept `InputEvent` of type `MotionEvent.SOURCE_MOUSE` in `onGenericMotionEvent()` | P0 | L | ✓ | N-007 | [NATIVE] | Test with USB HID mouse; Bluetooth may behave differently |
| N-014 | Implement `EventChannel` (`keymapper/events`): broadcast `keyIntercepted` events to Flutter | P1 | M | ✓ | N-002 | [IPC] | For debug HUD |
| N-015 | Implement `EventChannel`: broadcast `profileAutoSwitched` events | P2 | M | | N-014 | [IPC] | |
| N-016 | Implement `BootReceiver`: on `ACTION_BOOT_COMPLETED`, restart service if last session had an active profile | P1 | M | ✓ | N-001 | [NATIVE] | |
| N-017 | Implement `onDestroy()` cleanup: cancel all coroutines, clear `instance`, reset state | P0 | S | ✓ | N-004 | [NATIVE] | Memory leak / ghost touches if skipped |
| N-018 | Write instrumented test: simulate `KeyEvent.ACTION_DOWN KEYCODE_W` → verify `dispatchGesture()` called with correct coords | P0 | L | N-003 | [NATIVE] | Use Mockito for `dispatchGesture` |
| N-019 | Write instrumented test: Hold key down for 200 ms → verify ≥10 dispatches at 16 ms interval | P0 | M | N-004 | [NATIVE] | |
| N-020 | Write instrumented test: press W+D simultaneously → verify diagonal joystick vector (normalized) | P0 | M | N-005 | [NATIVE] | |

---

## Phase 3 — Native Android: Overlay Service
> Goal: Floating HUD renders over games; survives orientation changes and game fullscreen.

| ID | Task | Priority | Effort | Status | Depends | Integrity Tag | Notes |
|----|------|----------|--------|--------|---------|---------------|-------|
| O-001 | Implement `OverlayService` as `ForegroundService`; request `SYSTEM_ALERT_WINDOW` at runtime | P0 | M | ✓ | F-003 | [PERM] | |
| O-002 | Inflate HUD layout via `WindowManager.addView()` with `TYPE_APPLICATION_OVERLAY` | P0 | M | ✓ | O-001 | | Use `FLAG_NOT_FOCUSABLE` to pass touches through |
| O-003 | Implement HUD drag: `onTouch` handler updates `WindowManager.LayoutParams` x/y | P1 | M | ✓ | O-002 | | |
| O-004 | Persist HUD position to `SharedPreferences`; restore on service start | P1 | S | ✓ | O-003 | [DATA] | |
| O-005 | Implement HUD collapse/expand toggle (full HUD ↔ single icon button) | P1 | M | ✓ | O-002 | | |
| O-006 | Implement HUD active profile name display; update via `LocalBroadcastManager` | P1 | M | ✓ | O-002 N-008 | | |
| O-007 | Implement HUD ON/OFF toggle button → calls `setActive` on `AccessibilityService` | P0 | S | ✓ | O-002 N-009 | [IPC] | |
| O-008 | Implement HUD "back to app" button → brings FPS KeyMapper Flutter app to foreground | P1 | S | ✓ | O-002 | | |
| O-009 | Handle `SCREEN_ORIENTATION_CHANGED` broadcast: re-anchor HUD position to screen edge | P2 | M | ✓ | O-004 | | |
| O-010 | Add persistent foreground notification with active profile name + "Disable" action | P0 | M | ✓ | O-001 | | Android 8+ mandatory for foreground services |
| O-011 | Test HUD visibility in fullscreen game (immersive sticky mode) on 3 OEM devices | P0 | M | O-002 | | MIUI / OneUI may block overlay; document workarounds |

---

## Phase 4 — Flutter UI: Permission Onboarding
> Goal: User can reach a fully functional state from a fresh install with zero prior knowledge.

| ID | Task | Priority | Effort | Status | Depends | Integrity Tag | Notes |
|----|------|----------|--------|--------|---------|---------------|-------|
| U-001 | Build `PermissionScreen` with step-by-step cards (Draw Over Apps → Accessibility Service) | P0 | M | ✓ | F-012 | [PERM] | |
| U-002 | Implement deep-link button → `Settings.ACTION_MANAGE_OVERLAY_PERMISSION` | P0 | S | ✓ | U-001 | [PERM] | |
| U-003 | Implement deep-link button → `Settings.ACTION_ACCESSIBILITY_SETTINGS` | P0 | S | ✓ | U-001 | [PERM] | |
| U-004 | Poll permission status with `WidgetsBindingObserver.didChangeAppLifecycleState` on resume | P0 | S | ✓ | U-001 | [PERM] | Auto-advance step when permission granted |
| U-005 | Show `PermissionScreen` automatically if any required permission is missing on app launch | P0 | S | ✓ | U-004 | [PERM] | |
| U-006 | Display real-time permission status indicators on `HomeScreen` (green check / red cross) | P1 | S | U-004 | [PERM] | |

---

## Phase 5 — Flutter UI: Profile Management
> Goal: Full profile CRUD with clear, error-free UX.

| ID | Task | Priority | Effort | Status | Depends | Integrity Tag | Notes |
|----|------|----------|--------|--------|---------|---------------|-------|
| U-101 | Build `HomeScreen`: profile grid/list with name, mapped key count, active badge | P0 | M | ✓ | D-008 | | |
| U-102 | Build `ProfileCreateDialog`: text field for name + optional package name input | P0 | S | ✓ | D-008 | | |
| U-103 | Implement profile delete with `AlertDialog` confirmation | P0 | S | ✓ | D-008 | [DATA] | |
| U-104 | Implement profile duplicate (deep-copy with new UUID + " (copy)" suffix) | P1 | S | ✓ | D-008 | [DATA] | |
| U-105 | Implement profile activation toggle with single-active enforcement | P0 | S | ✓ | D-008 N-008 | [IPC] | |
| U-106 | Implement profile export: invoke `ProfileRepository.exportToJson()`, show share sheet | P1 | M | D-005 | [DATA] | |
| U-107 | Implement profile import: file picker → `ProfileRepository.importFromJson()` → show success/error | P1 | M | D-006 | [DATA] | |
| U-108 | Handle empty state: show illustrated empty state with "Create your first profile" CTA | P2 | S | U-101 | | |

---

## Phase 6 — Flutter UI: Mapping Editor
> Goal: Users can create any mapping configuration via intuitive visual drag-and-drop.

| ID | Task | Priority | Effort | Status | Depends | Integrity Tag | Notes |
|----|------|----------|--------|--------|---------|---------------|-------|
| U-201 | Build `MappingEditorScreen` scaffold: full-screen dark canvas with AppBar | P0 | S | ✓ | F-005 | | |
| U-202 | Implement background screenshot loader from gallery (`image_picker`) | P1 | M | ✓ | U-201 | | |
| U-203 | Implement `_GridBackground` widget: subtle dot/grid pattern when no screenshot loaded | P2 | S | ✓ | U-201 | | |
| U-204 | Build `KeyCaptureDialog`: `KeyboardListener` focus, detect `KeyDownEvent`, display key label | P0 | L | ✓ | F-006 | | Critical path — no custom mapping without this |
| U-205 | Add mouse button chips (Left Click, Right Click, Middle Click, Mouse Move) to `KeyCaptureDialog` | P0 | S | ✓ | U-204 | | |
| U-206 | Implement USB HID → Android KeyCode translation table in `KeyCodeMapper` utility | P0 | L | ✓ | F-005 | [NATIVE] | At least 80 common keys; edge cases: numpad, F-keys, media keys |
| U-207 | Build `ActionTypeDialog`: 5 options with icon, title, description per action type | P0 | M | ✓ | F-006 | | |
| U-208 | Implement "Add Mapping" flow: KeyCapture → duplicate guard → ActionType → place at center | P0 | M | ✓ | U-204 U-207 | | |
| U-209 | Build `_DraggableMappingChip`: long-press drag, scale animation, color by action type | P0 | L | ✓ | F-006 | | |
| U-210 | Implement drag boundary clamp: chip position cannot leave canvas bounds | P1 | S | ✓ | U-209 | | |
| U-211 | Build `MappingDetailDialog`: show current key + action type; allow key re-capture | P0 | M | ✓ | U-204 U-207 | | |
| U-212 | Add Hold params to `MappingDetailDialog`: `holdIntervalMs` slider (8–200 ms) | P0 | S | ✓ | U-211 | | |
| U-213 | Add Joystick params: `joystickRadius` slider (50–300 px); show center point input | P0 | M | ✓ | U-211 | | |
| U-214 | Add Swipe params: `swipeEndPosition` tap-to-set on canvas; `swipeDurationMs` slider | P0 | M | ✓ | U-211 | | |
| U-215 | Add Mouse Move params: `mouseSensitivity` slider (0.1–5.0); `invertY` toggle; aim center tap-to-set | P0 | M | ✓ | U-211 | | |
| U-216 | Implement swipe arrow visualization: dashed `CustomPainter` arrow from start to end when swipe mapping selected | P1 | M | ✓ | U-209 | | |
| U-217 | Implement joystick radius ring visualization: semi-transparent `CustomPainter` circle | P1 | S | ✓ | U-209 | | |
| U-218 | Implement delete mapping: trash icon in `MappingDetailDialog` with confirm | P0 | S | ✓ | U-211 | | |
| U-219 | Implement "Save & Activate": persist profile + push to native via `AccessibilityBridge` | P0 | M | ✓ | D-002 N-008 | [DATA] [IPC] | |
| U-220 | Handle unsaved changes guard: show "Discard changes?" dialog on back press if dirty | P1 | S | ✓ | U-219 | | |

---

## Phase 7 — Flutter UI: Settings & HUD Feedback
> Goal: App feels complete; users can tune behavior globally.

| ID | Task | Priority | Effort | Status | Depends | Integrity Tag | Notes |
|----|------|----------|--------|--------|---------|---------------|-------|
| U-301 | Build `SettingsScreen`: global sensitivity, theme, language, haptic, notification | P1 | M | ✓ | F-005 | | |
| U-302 | Implement global mouse sensitivity override | P1 | S | ✓ | U-301 N-011 | [IPC] | |
| U-303 | Implement Dark / Light theme toggle; persist in memory (no localStorage) | P2 | S | ✓ | U-301 | | |
| U-304 | Implement haptic feedback on key intercept event (via `HapticFeedback.lightImpact()`) | P2 | S | ✓ | N-014 | | |
| U-305 | Implement Korean / English localization with `flutter_localizations` | P2 | L | ✓ | U-301 | | |
| U-306 | Build debug overlay screen: live `keyIntercepted` event stream from `EventChannel` | P2 | M | ✓ | N-014 | | Developer mode only |

---

## Phase 8 — Auto Profile Switching
> Goal: Profile activates automatically when target game is launched.

| ID | Task | Priority | Effort | Status | Depends | Integrity Tag | Notes |
|----|------|----------|--------|--------|---------|---------------|-------|
| A-001 | Implement `getActivePackage` in `AccessibilityService`: return `rootInActiveWindow?.packageName` | P2 | S | ✓ | N-001 | [NATIVE] | |
| A-002 | Poll foreground package every 2 s in `OverlayService`; compare against all profile `packageName` fields | P2 | M | ✓ | A-001 O-001 | | |
| A-003 | On package match: call `setMappings` + `setActive(true)` for matched profile; deactivate previous | P2 | M | ✓ | A-002 N-009 | [IPC] | |
| A-004 | Broadcast `profileAutoSwitched` event to Flutter via `EventChannel` | P2 | S | ✓ | A-003 N-015 | [IPC] | |
| A-005 | Show snackbar / toast in Flutter app when auto-switch occurs (if app is in foreground) | P3 | S | ✓ | A-004 | | |

---

## Phase 9 — Quality Assurance
> Goal: All 10 Acceptance Criteria pass. No regressions.

| ID | Task | Priority | Effort | Status | Depends | Integrity Tag | Notes |
|----|------|----------|--------|--------|---------|---------------|-------|
| Q-001 | Verify AC-01: full create → map 5 keys → save → activate flow | P0 | M | ✓ | U-219 | | |
| Q-002 | Verify AC-02: W/A/S/D joystick produces visible touch at correct coords | P0 | M | ✓ | N-005 | [NATIVE] | |
| Q-003 | Verify AC-03: mouse delta → continuous swipe at aim center | P0 | M | ✓ | N-007 N-013 | [NATIVE] | |
| Q-004 | Verify AC-04: data persists after force-stop + reboot | P0 | S | ✓ | D-009 | [DATA] | |
| Q-005 | Verify AC-05: export → clear → import → mapping identical | P1 | S | ✓ | D-010 | [DATA] | |
| Q-006 | Verify AC-06: HUD visible and toggle works during fullscreen game | P0 | M | ✓ | O-011 | | Test on 3+ OEMs |
| Q-007 | Verify AC-07: full smoke test on Android 8.0, 10, 12, 14 | P0 | XL | ✓ | All | | Use emulator matrix for 8/10; real devices for 12/14 |
| Q-008 | Verify AC-08: toggle OFF → no more key interception within 1 frame | P0 | S | ✓ | N-009 | [NATIVE] | |
| Q-009 | Verify AC-09: key press with no active profile → no crash | P0 | S | ✓ | N-002 | [NATIVE] | |
| Q-010 | Verify AC-10: onboarding deep links work on Samsung / Pixel / Xiaomi | P0 | M | ✓ | U-002 U-003 | [PERM] | |
| Q-011 | Edge case: connect / disconnect keyboard mid-session → no crash | P1 | S | ✓ | N-002 | [NATIVE] | |
| Q-012 | Edge case: activate profile with 0 mappings → graceful no-op | P1 | S | ✓ | N-008 | | |
| Q-013 | Edge case: concurrent key presses exceeding 10 simultaneous touches (dispatchGesture limit) → log warning, no crash | P1 | M | ✓ | N-005 | [NATIVE] | |
| Q-014 | Memory leak check: Accessibility Service run for 30 min → no heap growth | P1 | M | ✓ | N-017 | | Use Android Profiler |
| Q-015 | Performance: measure key event → touch inject latency with custom `SystemClock.elapsedRealtimeNanos()` logging | P0 | M | ✓ | N-002 | | Target ≤16 ms |
| Q-016 | Security: import crafted malformed JSON → verify rejection without crash | P1 | S | ✓ | D-007 | [DATA] | |

---

## Phase 10 — Release Preparation
> Goal: Shippable build ready for internal testing.

| ID | Task | Priority | Effort | Status | Depends | Integrity Tag | Notes |
|----|------|----------|--------|--------|---------|---------------|-------|
| R-001 | Update `versionCode` / `versionName` in `build.gradle` | P0 | S | ✓ | All Q | | |
| R-002 | Configure ProGuard / R8 rules to keep `AccessibilityService`, `BootReceiver`, and all model classes | P0 | M | ✓ | Q-007 | | Missing rule = release build crash |
| R-003 | Generate signed release APK / AAB; verify Accessibility Service still appears in Android Settings | P0 | M | ✓ | R-002 | | |
| R-004 | Write `PRIVACY_POLICY.md`: describe key/mouse data usage (processed locally, never transmitted) | P1 | S | ✓ | — | | Required for Play Store |
| R-005 | Write `README.md` with setup guide, permission instructions, known OEM quirks | P1 | M | ✓ | — | | |
| R-006 | Create internal test track on Play Console or distribute APK via Firebase App Distribution | P2 | M | ✓ | R-003 | | |

---

## Dependency Graph (Critical Path)

```
F-001 → F-002 → F-003
      → F-004
      → F-005 → F-006 → F-008 (unit test)
                       → D-001 → D-002 → D-008 → U-101 → U-105
                                       → D-003
                       → D-005 → D-006 → D-007
              → F-007 → F-009 (unit test)
      → F-010 → F-011
              → N-001 → N-002 → N-003 → Q-003
                               → N-004 → Q-002
                               → N-005 (joystick) → Q-002
                               → N-007 → N-013 → Q-003
              → F-012 → N-008 → U-219 → Q-001

BLOCKER CHAIN (must finish before any QA):
F-001 → F-010 → F-011 → N-001 → N-002 → N-003/N-004/N-005 → Q-002/Q-003
F-001 → F-006 → D-002 → D-008 → U-219 → Q-001/Q-004
F-001 → F-003 → O-001 → O-002 → O-007 → Q-006
```

---

## Risk Register

| Risk | Impact | Probability | Mitigation |
|------|--------|-------------|------------|
| `dispatchGesture()` latency >16 ms on low-end devices | High | Medium | Benchmark early (Q-015); fall back to 32 ms target on API <30 |
| Mouse raw delta unavailable without root on some devices | High | Medium | Test N-013 on 5+ devices in Phase 2; document limitation |
| Anti-cheat detection (GameGuard, XIGNCODE) blocks injected touches | Medium | High | Cannot fix; document unsupported games; explore Shizuku path in v2 |
| OEM overlay blocking (MIUI, HyperOS) | High | Medium | O-011 test; provide manual Settings workaround guide |
| `KeyboardListener` misses keys in certain IME states | Medium | Low | Test with Gboard, Samsung Keyboard active; use `RawKeyboard` fallback if needed |
| Profile data corruption on concurrent write | High | Low | D-002 atomic write pattern; D-003 backup; D-009 test |
| Flutter `MethodChannel` callback on wrong thread | Medium | Low | Ensure all channel calls use `Handler(Looper.getMainLooper())` on Kotlin side |

---

## Task Count Summary

| Phase | Total Tasks | P0 Tasks | P1 Tasks |
|-------|-------------|----------|----------|
| Phase 0 — Foundation | 14 | 11 | 3 |
| Phase 1 — Data Layer | 10 | 4 | 6 |
| Phase 2 — Native: A11y Service | 20 | 13 | 4 |
| Phase 3 — Native: Overlay | 11 | 4 | 5 |
| Phase 4 — UI: Permissions | 6 | 5 | 1 |
| Phase 5 — UI: Profiles | 8 | 4 | 3 |
| Phase 6 — UI: Mapping Editor | 20 | 13 | 4 |
| Phase 7 — UI: Settings | 6 | 0 | 2 |
| Phase 8 — Auto Switch | 5 | 0 | 0 |
| Phase 9 — QA | 16 | 10 | 5 |
| Phase 10 — Release | 6 | 3 | 2 |
| **TOTAL** | **122** | **67** | **35** |

