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

## Lives and continue (Sandbox account, real device)
- [ ] Continuing costs 1, 2, then 4 lives in the same game; after the third there is no button. A new game starts at 1 again.
- [ ] With enough lives no payment sheet opens; otherwise only the missing lives are charged.
- [ ] Home: both packs add the right number of lives.
- [ ] Deleting and reinstalling the app brings the lives back (iCloud on).
- [ ] Continuing clears three rows, deals new pieces and keeps the score.
- [ ] Cancelling returns to the same card with no error text.
- [ ] Killing the app during payment: the lives and the finished game are both there after relaunch.
- [ ] Ask to Buy: `Ana menü` keeps the game; approval while the app is closed gives the lives at next launch.
- [ ] Refunding unused lives removes them after relaunch.
- [ ] Airplane mode: the card works, with the button hidden or an error shown.
- [ ] A continued score raises the record on Home but not on the Game Center leaderboard, also after relaunch.
- [ ] Challenge and duel never show the button.
- [ ] iPhone SE: the whole card is visible.

## Friends: Challenge (iOS 26+, two Apple accounts)
- [ ] Create a challenge, play it on both phones: ranking is correct.
- [ ] A score below the personal best still counts as an attempt.
- [ ] Leaving mid-game submits the current score.
- [ ] Relaunching the app does not use up an attempt.
- [ ] `Play` in the Games app opens a new attempt, with the app running and fully closed.

## Friends: 1v1 Duel (two iPhones, Game Center friends)
- [ ] Invite is accepted with the app open, in the background and fully closed.
- [ ] Both phones show the same pieces and the same result.
- [ ] No local network permission prompt appears, or it has a proper explanation.
- [ ] Airplane mode for under 10 s: the match continues. Longer: the match does not count on either phone.
- [ ] Backgrounding or a phone call does not stop the clock.
- [ ] Leaving gives the win to the other player.
- [ ] Rematch starts when both tap `Tekrar oyna`, with the board visible.
- [ ] Wi-Fi vs cellular works.
- [ ] Solo save and high score are unchanged after a duel.
- [ ] iOS 18-25: Friends page shows the two duels, without the challenge.

## Friends: Room code duel (iPhone + iPhone, iPhone + Android)
- [ ] Works while signed out of Game Center.
- [ ] The code sent from the share sheet joins the room, also when pasted with spaces.
- [ ] The match waits while the room owner is in another app and starts when they return.
- [ ] Both phones show the same pieces and the same result; rematch starts when both ask.
- [ ] Airplane mode for under 10 s: no move is lost. Longer: the other player wins.
- [ ] First connection after 15 idle minutes succeeds (the free server is asleep).
- [ ] A wrong code shows an error and keeps the typed code.

## Duel history
- [ ] A finished duel appears at the top of `Geçmiş`, with the same scores as the result card (room code and Game Center).
- [ ] Leaving mid-game is listed as a loss; a match that did not count is not listed.
- [ ] The list survives a restart; `Geçmişi sil` asks first and empties it.

## Regression / Stability
- [ ] No duplicated animations after repeated Home <-> Game navigation.
- [ ] No unexpected memory growth during repeated Loading/Home/Game cycles.
- [ ] No force unwrap crash paths triggered in basic navigation.
