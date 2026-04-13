# FPS KeyMapper (v1.0.0)
게임하다 뽀딱질나서 만든 어플

A powerful Android tool to bridge hardware keyboard/mouse to touch input for mobile gaming.

## Key Features
- **Visual Mapping Editor:** Create custom mappings with drag-and-drop.
- **Action Types:** Tap, Hold, Joystick (wasd), Swipe, and Mouse Move.
- **Floating HUD:** Real-time profile switching and toggle from a persistent overlay.
- **Auto-Profile Switching:** Activates your preset profiles based on the foreground application.
- **Zero Latency:** Native Android Accessibility Service implementation for high-performance input.
- **Privacy-First:** Local processing only. No internet permissions.

## Installation & Setup
1. **Grant Permissions:** Follow the onboarding screen to enable 'Display Over Apps' and 'Accessibility Service'.
2. **Create a Profile:** Add a new game profile and enter the target package name for auto-switching.
3. **Configure Mappings:** Load a game screenshot and place your keys on the screen.
4. **Activate & Play:** Toggle the service from the HUD and start gaming.

## Technical Details
- **Architecture:** Flutter (UI) + Kotlin (Native Service).
- **Minimum SDK:** 26 (Android 8.0).
- **Target SDK:** 34 (Android 14).

## Developer Guide
See `others/keymapper_requirements.md` for full implementation details and API contracts.
For task tracking, see `others/keymapper_tasklist.md`.

## License
MIT License. Created in April 2026.
