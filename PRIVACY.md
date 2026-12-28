# Privacy Policy — POSTPOP

Last updated: 28 December 2026.

POSTPOP (bundle id `com.postpopapp.game`) can be played offline. Rankings, leagues, optional sign-in, ads, analytics and notifications use the network only after the player opts in. The public policy is `docs/privacy/index.html`. Host that page at a public URL and paste the URL into App Store Connect and Google Play.

## Data we collect

The game does not create an account until the player joins rankings or leagues, or signs in with Google or Apple. Until then, nothing about the player is sent to us.

If the player joins:

- Firebase Auth creates an anonymous account, or links Google or Apple. Firebase stores the account email and the name the provider sends. Other players see only the public ranking name.
- Rankings and leagues receive the user id, the public name, and each round's stats (score, length, parcels stacked, perfects, combos, mistakes, fragile parcels saved).
- A cloud copy of progress is stored for a linked Google or Apple account.

The player can leave rankings, sign out, or delete the online data in Settings → Account. Deletion is also described at `https://postpop-game.pages.dev/delete-account/`.

## Data stored on your device

The game writes a save file on the device so it can remember coins, scores, challenges, cosmetic choices, and sound settings. That file stays on the device unless the player links an account and the cloud copy is uploaded. Deleting the app deletes the local file.

## Ads

POSTPOP shows Google AdMob ads: rewarded videos the player chooses to watch (one more life, double coins) and an occasional full-screen ad between rounds. Google receives device data such as the IP address, device model, language, a device or advertising identifier, and ad interactions. In the EEA, UK and Switzerland the game asks for consent with Google's form first (change it in Settings → Ad privacy). On iPhone the game asks for tracking permission; if the player declines, Apple's advertising identifier is not used.

Release builds show no ads until the production AdMob app and unit ids are filled in. Debug and profile builds use Google's sample ids.

## Analytics

The first launch asks whether to share anonymous stats. If the answer is no, or unanswered, nothing is sent. If the answer is yes, Google Analytics for Firebase receives usage events. Analytics does not send the advertising identifier.

## Network

You can play with no network connection. Then there are no ads, and rounds played offline do not count for the rankings.

## Notifications

The game asks whether you want reminders (streak, league close, new missions, league result). If you say no, nothing is sent. If you say yes, reminders are scheduled on the phone, and Firebase Cloud Messaging creates an install identifier. If you play in the leagues, that identifier and your language are stored on your account for the weekly result. Turning notifications off in the game removes the identifier. You can also turn them off in the phone's settings.

## In-app purchases

You can buy coins, bundles and "Remove ads". The App Store or Google Play handles the payment; we never see your card, name or email. The store tells the game only which product you bought and a transaction id, kept in your save so a purchase is never granted twice. If you allowed anonymous stats, the product you bought is sent too.

## Children

The game is not directed at children under 13 and does not knowingly collect data from them.

## Changes

This policy is updated before any version that changes what data is shared ships.

## Contact

Use the support link on the App Store or Google Play product page.
