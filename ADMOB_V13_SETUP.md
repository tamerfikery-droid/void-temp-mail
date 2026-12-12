# VOID TEMP MAIL V1.3 — test ads and rewarded membership

## Owner-supplied identifiers (reference only, never used in test requests)
- App: ca-app-pub-1966676956715678~5469818946
- Banner: ca-app-pub-1966676956715678/3306690039
- Interstitial: ca-app-pub-1966676956715678/6964357304
- Rewarded: ca-app-pub-1966676956715678/2531509460

The screenshot shows Partner bidding enabled on the supplied banner and the previous list was filtered to Partner bidding. Standard units must be created for direct AdMob usage. Serving type cannot be changed after creation. Do not delete units until confirmed unnecessary. The app uses the official Google sample app ID and dedicated Android test ad unit IDs, only in debug builds. These ads do not earn revenue. No real ad requests, purchases, subscriptions or remote account are enabled. No mail feature is gated behind ads. Interstitial is only a user-triggered test preview, not automatic. Banner appears in Generate & manage, below address controls, on sufficiently wide screens. Test ads must be enabled explicitly from VIP, consent eligibility checked through UMP; if the demo app's consent configuration is unavailable, ads may not appear. No fake rewards: a point is recorded only on the SDK reward callback, after the ad closes. Points are capped at five and redeemed separately: one point = one hour, three = six hours, five = 24 hours; VIP removes test ads while active. Points and expiration are local and not tamper-resistant against clock changes, root or modified apps; no server-side verification. Only ad removal is implemented as a VIP benefit, not encrypted export or extra widgets.

## Before commercial release
- Confirm Mail.tm permission for ad-supported and VIP model or select a commercial provider. Its terms prohibit selling a mere API wrapper; no assumption that ads are authorized.
- Complete the AdMob payment profile, app readiness review and supported store linking. Create standard direct-serving ad units and supply those IDs; verify app ID; configure consent messages, privacy options, age treatment and privacy disclosures. Do not enable real ads in debug builds. No artificial impressions/clicks. For production rewards, implement and verify SSV and secure entitlement strategy. Test on physical Android, including consent, reward cancel, no fill, no internet, persistence, expiry, lock and deletion. Update Google Play Data safety and privacy policy. This patch does not enable production ads; activation requires further code changes and approval.
- Official references: https://developers.google.com/admob/flutter/test-ads ; https://developers.google.com/admob/flutter/privacy ; https://developers.google.com/admob/flutter/rewarded ; https://support.google.com/admob/answer/13546670 ; https://support.google.com/admob/answer/10564477 ; https://docs.mail.tm/

## Build status
Structural checks and patch application verified locally; no Flutter/Android SDK available, no APK generated or SDK/device execution performed. Existing GitHub workflow is deliberately unchanged. Run Flutter analyze/test/build on GitHub. This patch targets exact V1.2.2 source; it does not modify mail.dart, controller.dart, themes or workflow.
