# Software Requirements Specification  
# FPS KeyMapper — Android Keyboard & Mouse Input Mapping Application

**Version:** 1.0.0  
**Platform:** Android (Flutter)  
**Date:** April 2026  
**Status:** Draft

---

## 1. Introduction

### 1.1 Purpose

This document defines the functional and non-functional requirements for **FPS KeyMapper**, an Android application built with Flutter that enables users to play FPS (First-Person Shooter) mobile games using a physical keyboard and mouse by translating hardware input events into simulated touch gestures on-screen.

### 1.2 Scope

FPS KeyMapper operates as a system-level overlay service on Android, intercepting keyboard and mouse events via the Android Accessibility Service and injecting corresponding touch gestures into any foreground application — primarily FPS games — without requiring root access.

### 1.3 Definitions

| Term | Definition |
|------|------------|
| **Key Mapping** | An association between a physical keyboard key or mouse button and a screen touch coordinate or gesture |
| **Game Profile** | A named collection of key mappings configured for a specific game |
| **Overlay** | A transparent UI layer rendered on top of other applications |
| **Accessibility Service** | Android system service granting privilege to observe and interact with the UI on behalf of users |
| **Touch Injection** | Programmatically dispatching simulated touch events to the Android input system |
| **Joystick Mapping** | A special mapping mode where directional keys (e.g., W/A/S/D) control a virtual on-screen joystick |
| **HUD** | Heads-Up Display; the minimal floating overlay shown during active gameplay |

### 1.4 Intended Audience

- Flutter/Android developers implementing the system
- QA engineers verifying behavior
- Product designers reviewing UX flows

---

## 2. Overall Description

### 2.1 Product Perspective

FPS KeyMapper runs as a persistent background service on Android. It has two operational modes:

1. **Configuration Mode** — The main Flutter app UI where users manage profiles and define key mappings.
2. **Active Mode** — A minimal floating overlay that intercepts input and dispatches touch gestures to the target game.

### 2.2 System Architecture Overview

```
┌─────────────────────────────────────────────────────┐
│                   Flutter UI Layer                  │
│   (Profile Manager, Mapping Editor, Settings)       │
└────────────────────┬────────────────────────────────┘
                     │ MethodChannel / EventChannel
┌────────────────────▼────────────────────────────────┐
│              Native Android Layer (Kotlin)          │
│  ┌──────────────────────┐  ┌──────────────────────┐ │
│  │ AccessibilityService │  │   OverlayService     │ │
│  │  - Key capture       │  │  - Floating HUD      │ │
│  │  - Touch injection   │  │  - Toggle button     │ │
│  │  - Mouse delta       │  │  - Profile indicator │ │
│  └──────────────────────┘  └──────────────────────┘ │
└─────────────────────────────────────────────────────┘
```

### 2.3 User Classes

| User Type | Description |
|-----------|-------------|
| **Casual Gamer** | Uses pre-made profiles or minimal customization |
| **Power User** | Builds highly tuned profiles with sensitivity adjustments |
| **Developer/Tester** | Uses debug overlay and logging features |

### 2.4 Operating Environment

- **Minimum Android Version:** Android 8.0 (API 26)
- **Target Android Version:** Android 14 (API 34)
- **Required Permissions:** `SYSTEM_ALERT_WINDOW`, `BIND_ACCESSIBILITY_SERVICE`, `FOREGROUND_SERVICE`, `RECEIVE_BOOT_COMPLETED`
- **Hardware:** Physical USB or Bluetooth keyboard; USB or Bluetooth mouse

---

## 3. Functional Requirements

---

### 3.1 Profile Management

#### FR-PM-01: Create Game Profile
The system shall allow users to create a named game profile with the following fields:
- Profile name (required)
- Target game package name (optional, for auto-activation)
- Background screenshot (optional, used as canvas in the mapping editor)

#### FR-PM-02: Edit Game Profile
The system shall allow users to edit all fields of an existing game profile at any time.

#### FR-PM-03: Delete Game Profile
The system shall allow users to delete a game profile along with all associated key mappings. A confirmation dialog shall be shown before deletion.

#### FR-PM-04: Duplicate Game Profile
The system shall allow users to duplicate an existing profile as a starting point for a new configuration.

#### FR-PM-05: Profile List View
The system shall display all saved profiles in a list, showing the profile name, number of mapped keys, and active/inactive status.

#### FR-PM-06: Profile Activation
The system shall allow only one profile to be active at a time. Activating a new profile automatically deactivates the previous one.

#### FR-PM-07: Auto Profile Switching
When a target game package name is specified and `QUERY_ALL_PACKAGES` permission is granted, the system shall automatically activate the corresponding profile when the target app is brought to the foreground, and deactivate when it is backgrounded.

#### FR-PM-08: Profile Import / Export
The system shall support exporting a profile as a `.json` file and importing a `.json` profile file from external storage, enabling profile sharing between users.

---

### 3.2 Key Mapping Editor

#### FR-ME-01: Open Mapping Editor
The system shall navigate the user to a full-screen mapping editor when a profile is selected or created.

#### FR-ME-02: Background Screenshot
The mapping editor shall support loading a screenshot from the device gallery to serve as the background canvas, giving the user accurate positional reference for the target game's UI.

#### FR-ME-03: Add New Mapping — Key Capture
When the user taps the add button, the system shall present a key capture dialog. The dialog shall detect and record the next physical key press from a connected keyboard or mouse and display its label.

- Physical letter/number keys shall display as their character label (e.g., `W`, `1`).
- Special keys shall display human-readable labels: `Space`, `Shift`, `Ctrl`, `Alt`, `Tab`, `Esc`, `Enter`, `Backspace`, `F1`–`F12`, arrow keys (`↑ ↓ ← →`).
- Mouse left/right/middle buttons shall be selectable from within the dialog via tap chips.
- Mouse movement (cursor delta) shall be assignable as a special "Mouse Move" input type.

#### FR-ME-04: Add New Mapping — Action Type Selection
After key capture, the system shall prompt the user to select an action type:

| Action Type | Description |
|-------------|-------------|
| **Tap** | Single touch event dispatched on key press |
| **Hold** | Touch held for the duration of the key press; repeated at a configurable interval |
| **Joystick** | Key contributes a directional vector to a virtual on-screen joystick |
| **Swipe** | Swipe gesture from a start point to a defined end point on key press |

#### FR-ME-05: Add New Mapping — Position Placement
After action type selection, the system shall place the new mapping button at the screen center. The user may then drag the button to any position on the canvas.

#### FR-ME-06: Drag to Reposition
All mapping buttons in the editor shall be repositionable by long-press drag. The button shall visually scale up and display a glow effect during drag. The position shall be saved on drag release.

#### FR-ME-07: Duplicate Key Guard
If the user attempts to capture a key that is already mapped within the same profile, the system shall display an error message and block the duplicate registration.

#### FR-ME-08: Edit Existing Mapping
Tapping a mapping button (non-drag) shall open a detail editing dialog allowing the user to:
- Change the assigned key (triggers re-capture dialog)
- Change the action type
- Adjust action-specific parameters (see FR-ME-09)

#### FR-ME-09: Action-Specific Parameters

**Hold action:**
- `holdIntervalMs` (integer, 8–200 ms): interval between repeated touch dispatches while key is held. Default: 16 ms.

**Joystick action:**
- `joystickRadius` (float, 50–300 px): radius of virtual joystick displacement. Default: 150 px.
- `joystickCenter` (Offset): center point of the virtual joystick ring.
- Multi-key vector summation: when multiple joystick-type keys are pressed simultaneously (e.g., W + D), the resultant touch vector shall be the normalized sum of individual direction vectors.

**Swipe action:**
- `swipeEndPosition` (Offset): touch endpoint of the swipe gesture.
- `swipeDurationMs` (integer, 50–500 ms): duration of the swipe animation. Default: 100 ms.

**Mouse Move action:**
- `mouseSensitivity` (float, 0.1–5.0): multiplier applied to raw mouse delta. Default: 1.5.
- `aimCenterX`, `aimCenterY` (Offset): the screen position the mouse movement pivots from (typically screen center).
- `invertY` (boolean): invert the vertical axis. Default: false.

#### FR-ME-10: Delete Mapping
Each mapping button in the editor shall have a delete option accessible from the detail dialog. Deletion requires a single confirmation tap.

#### FR-ME-11: Visual Type Differentiation
Mapping buttons shall be visually distinguished by action type using color coding:

| Action Type | Color |
|-------------|-------|
| Tap | Blue |
| Hold | Orange |
| Joystick | Green |
| Swipe | Purple |
| Mouse Move | Red |

#### FR-ME-12: Swipe Endpoint Visualization
When a swipe mapping is selected in the editor, a dashed arrow shall be drawn from the start position to the configured swipe end position.

#### FR-ME-13: Joystick Radius Visualization
When a joystick mapping is selected, a semi-transparent circle shall be rendered showing the joystick radius boundary.

#### FR-ME-14: Save and Activate
A "Save & Activate" button shall persist all mapping data to local storage via `SharedPreferences` and transmit the updated configuration to the native `AccessibilityService` via `MethodChannel`.

---

### 3.3 Active Overlay (HUD)

#### FR-HUD-01: Floating Overlay Permission
The system shall request `SYSTEM_ALERT_WINDOW` permission before enabling the overlay. If denied, the system shall navigate the user to Android Settings.

#### FR-HUD-02: Minimal HUD Display
During active gameplay, a minimal floating HUD shall be rendered over the screen showing:
- Active profile name
- A toggle button (ON/OFF)
- A quick-access button to return to the configuration screen

#### FR-HUD-03: HUD Draggable
The HUD widget shall be draggable to any corner of the screen and its position shall persist across sessions.

#### FR-HUD-04: HUD Collapse Mode
The user shall be able to minimize the HUD to a single icon button to minimize screen obstruction.

#### FR-HUD-05: Toggle Active State
Tapping the ON/OFF toggle in the HUD shall enable or disable key event interception without exiting the active profile.

---

### 3.4 Input Interception & Touch Injection

#### FR-II-01: Accessibility Service Activation
The system shall guide the user through enabling the Accessibility Service in Android Settings. If the service is not enabled, all active features shall be disabled with a clear prompt.

#### FR-II-02: Key Event Capture
The `AccessibilityService` shall intercept `KeyEvent.ACTION_DOWN` and `KeyEvent.ACTION_UP` events from physical keyboards. Intercepted events shall return `true` (consumed) to prevent them from propagating to the active game.

#### FR-II-03: Mouse Movement Capture
The system shall capture relative mouse movement delta (`dx`, `dy`) from a connected pointing device and convert it to swipe gestures representing camera/aim movement.

#### FR-II-04: Touch Dispatch — Tap
On `ACTION_DOWN` for a Tap-type mapping, the system shall dispatch a `GestureDescription` containing a `StrokeDescription` at the configured coordinate with a 50 ms duration.

#### FR-II-05: Touch Dispatch — Hold
On `ACTION_DOWN` for a Hold-type mapping, the system shall initiate a repeating coroutine that dispatches touch events at the configured interval. The coroutine shall be cancelled on `ACTION_UP`.

#### FR-II-06: Touch Dispatch — Joystick
The system shall maintain a set of currently pressed joystick-type keys. On any joystick key down or up event, the system shall compute the normalized resultant vector from all active directional keys and dispatch a swipe gesture from the joystick center to the computed target position.

#### FR-II-07: Touch Dispatch — Swipe
On `ACTION_DOWN` for a Swipe-type mapping, the system shall dispatch a `GestureDescription` stroking from the configured start position to the end position over the configured duration.

#### FR-II-08: Touch Dispatch — Mouse Move
For each mouse delta event, the system shall dispatch a short-duration swipe gesture (≈16 ms) from the aim center offset by `(dx * sensitivity, dy * sensitivity)`, optionally inverting the Y axis.

#### FR-II-09: Multi-Touch Concurrency
The system shall support simultaneous dispatch of multiple independent touch gestures (e.g., joystick movement + firing + reloading) by managing separate `GestureDescription` instances.

#### FR-II-10: Service Restart on Boot
The `AccessibilityService` shall restart automatically after device reboot if a profile was active before shutdown, using `RECEIVE_BOOT_COMPLETED`.

---

### 3.5 Permission Management

#### FR-PERM-01: Permission Onboarding Screen
On first launch, the system shall present a structured onboarding flow requesting:
1. `SYSTEM_ALERT_WINDOW` (Draw Over Other Apps)
2. Accessibility Service activation

Each step shall include a clear description of why the permission is needed and a deep-link button to the relevant Android Settings page.

#### FR-PERM-02: Permission Status Indicators
The main screen shall display the current grant status of each required permission with visual indicators (granted / denied / not checked).

#### FR-PERM-03: Re-request on Revocation
If a required permission is revoked while the service is running, the system shall gracefully stop the active service and notify the user via a notification.

---

### 3.6 Settings

#### FR-SET-01: Global Sensitivity Override
A global mouse sensitivity multiplier (0.1–5.0) shall be available in Settings, overriding per-mapping values.

#### FR-SET-02: Dark / Light Theme
The app shall support Dark Mode and Light Mode, defaulting to the system preference.

#### FR-SET-03: Notification Channel
The app shall maintain a persistent foreground service notification while the overlay/accessibility service is active, as required by Android policy. The notification shall display the active profile name and a quick-disable action.

#### FR-SET-04: Language Support
The UI shall support at minimum English and Korean (한국어).

#### FR-SET-05: Feedback Vibration
An optional haptic feedback vibration shall occur when a key is successfully intercepted, configurable in Settings.

---

## 4. Non-Functional Requirements

### 4.1 Performance

| Requirement | Target |
|-------------|--------|
| **NFR-PERF-01** Key event to touch injection latency | ≤ 16 ms (1 frame at 60 fps) |
| **NFR-PERF-02** Mouse delta to swipe injection latency | ≤ 16 ms |
| **NFR-PERF-03** App cold start time | ≤ 2 seconds |
| **NFR-PERF-04** Memory footprint (overlay service running) | ≤ 80 MB |
| **NFR-PERF-05** CPU usage during active gaming | ≤ 5% average |

### 4.2 Reliability

- **NFR-REL-01:** The `AccessibilityService` shall recover automatically from crashes without user intervention within 3 seconds.
- **NFR-REL-02:** Profile data shall survive app force-stop, device reboot, and OS-initiated process kills.
- **NFR-REL-03:** The system shall not corrupt existing profile data during import operations (atomic write pattern required).

### 4.3 Usability

- **NFR-USE-01:** A first-time user with no prior experience shall be able to create a functional key mapping profile within 5 minutes using the onboarding flow.
- **NFR-USE-02:** All interactive elements shall meet a minimum touch target size of 44×44 dp.
- **NFR-USE-03:** The mapping editor shall support both portrait and landscape orientations.

### 4.4 Compatibility

- **NFR-COMP-01:** The application shall function on all Android devices running API 26 or higher without root access.
- **NFR-COMP-02:** The application shall support USB HID keyboards and mice as well as Bluetooth HID devices.
- **NFR-COMP-03:** The touch injection mechanism shall comply with the `AccessibilityService.dispatchGesture()` API contract and shall not rely on undocumented system calls.

### 4.5 Security

- **NFR-SEC-01:** Profile data stored in `SharedPreferences` shall not include personally identifiable information.
- **NFR-SEC-02:** Imported JSON profile files shall be validated and sanitized before being applied to prevent malformed data injection.
- **NFR-SEC-03:** The application shall declare only the minimum required permissions in `AndroidManifest.xml`.

### 4.6 Maintainability

- **NFR-MAINT-01:** All `MethodChannel` interfaces between Flutter and Kotlin shall be documented with parameter types and return values.
- **NFR-MAINT-02:** Native Kotlin code shall follow the MVVM pattern; Flutter code shall use the Provider or Riverpod state management pattern.
- **NFR-MAINT-03:** Unit tests shall cover all `KeyMapping` serialization/deserialization logic.

---

## 5. System Constraints

| Constraint | Description |
|------------|-------------|
| **SC-01** | Touch injection is limited to `AccessibilityService.dispatchGesture()` — no root, no ADB shell injection at runtime |
| **SC-02** | `GestureDescription` allows a maximum of 10 simultaneous strokes per gesture |
| **SC-03** | Mouse pointer capture (hiding system cursor and receiving raw delta) requires `InputManager` access; on non-rooted devices this may be limited to USB mice only |
| **SC-04** | Some anti-cheat systems (e.g., GameGuard, XIGNCODE) may detect `AccessibilityService`-injected touches as non-human; the app cannot guarantee compatibility with all games |
| **SC-05** | `SYSTEM_ALERT_WINDOW` behavior is manufacturer-dependent on certain OEM ROMs (e.g., MIUI, OneUI) and may require additional settings steps |

---

## 6. Data Requirements

### 6.1 KeyMapping Entity

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `id` | String (UUID) | Yes | Unique identifier |
| `keyCode` | Int | Yes | USB HID usage code of the physical key |
| `keyLabel` | String | Yes | Human-readable key name displayed in UI |
| `x` | Double | Yes | Absolute screen X coordinate (pixels) |
| `y` | Double | Yes | Absolute screen Y coordinate (pixels) |
| `actionType` | Enum | Yes | `tap` \| `hold` \| `joystick` \| `swipe` \| `mouseMove` |
| `swipeEndX` | Double | No | Swipe gesture end X (required if `actionType = swipe`) |
| `swipeEndY` | Double | No | Swipe gesture end Y (required if `actionType = swipe`) |
| `swipeDurationMs` | Int | No | Swipe duration in milliseconds. Default: 100 |
| `joystickRadius` | Double | No | Joystick displacement radius. Default: 150 |
| `holdIntervalMs` | Int | No | Hold repeat interval. Default: 16 |
| `mouseSensitivity` | Double | No | Mouse delta multiplier. Default: 1.5 |
| `invertY` | Boolean | No | Invert vertical mouse axis. Default: false |

### 6.2 GameProfile Entity

| Field | Type | Required | Description |
|-------|------|----------|-------------|
| `id` | String (UUID) | Yes | Unique identifier |
| `gameName` | String | Yes | Display name of the profile |
| `packageName` | String | No | Android package name for auto-activation |
| `screenshotPath` | String | No | Local path to editor background image |
| `mappings` | List\<KeyMapping\> | Yes | All key mappings for this profile |
| `isActive` | Boolean | Yes | Whether this profile is currently active |
| `createdAt` | ISO 8601 String | Yes | Creation timestamp |
| `updatedAt` | ISO 8601 String | Yes | Last modification timestamp |

### 6.3 Storage

- All profiles are persisted as a JSON array in `SharedPreferences` under the key `game_profiles`.
- Profile screenshots are stored in the app's private external cache directory.
- A backup of the last-known-good profile state shall be maintained to recover from write failures.

---

## 7. MethodChannel API Contract

### Channel: `keymapper/service`

| Method | Parameters | Returns | Description |
|--------|-----------|---------|-------------|
| `setMappings` | `{ mappings: Map<String, Map<String, Any>> }` | `Boolean` | Push full mapping list to native service |
| `setActive` | `{ active: Boolean }` | `Boolean` | Enable/disable interception |
| `setJoystickConfig` | `{ x, y, radius: Double }` | `Boolean` | Update joystick anchor and radius |
| `setMouseConfig` | `{ aimX, aimY, sensitivity: Double, invertY: Boolean }` | `Boolean` | Update mouse aim config |
| `checkPermissions` | — | `Map<String, Boolean>` | Returns overlay and accessibility grant status |
| `getActivePackage` | — | `String?` | Returns foreground app package name |

### Channel: `keymapper/events` (EventChannel)

| Event | Payload | Description |
|-------|---------|-------------|
| `keyIntercepted` | `{ keyCode: Int, label: String, action: String }` | Fired each time a key is intercepted (for debug HUD) |
| `profileAutoSwitched` | `{ profileId: String, packageName: String }` | Fired when auto profile switching occurs |

---

## 8. User Interface Requirements

### 8.1 Screen Inventory

| Screen | Description |
|--------|-------------|
| **Splash / Onboarding** | First-launch permission walkthrough |
| **Home — Profile List** | Grid/list of all profiles with status indicators |
| **Profile Create/Edit** | Form for profile metadata |
| **Mapping Editor** | Full-screen drag-and-drop key mapping canvas |
| **Key Capture Dialog** | Modal for capturing physical key input |
| **Action Type Dialog** | Modal for selecting action type |
| **Mapping Detail Dialog** | Modal for editing per-mapping parameters |
| **Settings** | Global sensitivity, theme, language, haptic, notification settings |
| **Permission Status** | Permission health-check screen with deep links |
| **Debug Overlay** | Developer-mode HUD showing real-time key events and touch coordinates |

### 8.2 Navigation Structure

```
App Launch
  └─ Onboarding (first run only)
       └─ Home (Profile List)
            ├─ Profile Create/Edit
            │    └─ Mapping Editor
            │         ├─ Key Capture Dialog
            │         ├─ Action Type Dialog
            │         └─ Mapping Detail Dialog
            ├─ Settings
            └─ Permission Status

Overlay (always-on-top, any screen)
  └─ Quick Toggle / Return to Home
```

---

## 9. Out of Scope (v1.0)

The following features are explicitly excluded from version 1.0 and may be considered for future releases:

- Cloud sync / profile sharing via server backend
- Gamepad / controller support
- Macro recording (sequence of timed key presses stored as replay)
- In-app screenshot capture (screen capture API requires additional permissions)
- Root-based input injection (`/dev/input/` direct write)
- iOS support
- PC companion app for profile editing
- Community profile marketplace

---

## 10. Acceptance Criteria

| ID | Criterion |
|----|-----------|
| AC-01 | User can create a profile, add ≥5 custom key mappings of different action types, save, and activate within one session without errors |
| AC-02 | Physical keyboard key presses on the W/A/S/D keys while active produce visible touch gestures at the configured joystick coordinates |
| AC-03 | Mouse delta movement produces continuous swipe gestures at the configured aim center |
| AC-04 | Profile data persists correctly after app force-stop and device reboot |
| AC-05 | Importing a valid exported `.json` profile reproduces the identical mapping configuration |
| AC-06 | The overlay HUD remains visible and functional while a game is running in the foreground |
| AC-07 | The app functions correctly on Android 8.0, 10, 12, and 14 test devices |
| AC-08 | Disabling the overlay toggle stops all key interception within ≤1 frame (16 ms) |
| AC-09 | No crash occurs when a key is pressed but no active profile is loaded |
| AC-10 | The onboarding flow successfully deep-links to the correct Android Settings pages on Samsung, Google Pixel, and Xiaomi devices |

