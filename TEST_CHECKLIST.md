# BlockNova Test Checklist

## SwiftUI Flow
- [ ] App launch -> `LoadingView` appears and animates smoothly.
- [ ] Loading completes once and navigates to Home (no repeat transitions).
- [ ] Return to app from background during loading does not cause duplicate loading animations.

## Home
- [ ] Home renders without stutter.
- [ ] High score on Home shows the new record after a record game.
- [ ] `Play` opens the game screen.
- [ ] `Settings` opens full screen and closes correctly.
- [ ] `Leaderboard` opens Game Center when signed in, otherwise shows the sign-in alert.

## Game Integration (Gameplay unchanged)
- [ ] Drag/drop still works as before.
- [ ] Score updates correctly after placements and line clears.
- [ ] Game Over shows SwiftUI overlay (not SpriteKit legacy overlay).
- [ ] `Replay` restarts game in place.
- [ ] `Home` returns to SwiftUI Home screen.
- [ ] In-game screen has no SwiftUI HUD overlap on gameplay area.
- [ ] Dragging follows the finger without a hitch, including the first drag after launch (real device).

## Settings
- [ ] Changing the theme mid-game keeps the board, tray, score and streak.
- [ ] Theme choice persists across app relaunch.
- [ ] Closing Settings after a theme change updates the Home Screen icon; no alert when the theme is unchanged.
- [ ] Music and sound toggles work independently.
- [ ] Game music stays silent while the player's own music is playing.
- [ ] Sound toggle persists across app relaunch.
- [ ] Haptic toggle persists across app relaunch.
- [ ] Closing Settings returns to previous screen cleanly.

## Regression / Stability
- [ ] No duplicated animations after repeated Home <-> Game navigation.
- [ ] No unexpected memory growth during repeated Loading/Home/Game cycles.
- [ ] No force unwrap crash paths triggered in basic navigation.
