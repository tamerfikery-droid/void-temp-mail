# VOID Temp Mail 1.1.0+2

Update on top of the working v1.0 repository. Does not change lib/mail.dart, GitHub workflow, package ID or secure storage key.

- QR: local encoding of the active email address, not credentials. Display only.
- Favorites: star and filter current inbox; flags retained in encrypted cache when messages remain in the provider inbox; they disappear with mailbox expiration/deletion or removal from returned inbox. Not permanent archiving.
- Five color palettes in settings; supports existing light/dark/system modes and Arabic/English.
- Expiry: visible warning in last 5 minutes and native notification if app is open, expiry alerts and notifications enabled, and Android permission granted. Once per mailbox per running session; not background alarm.
- Server: last observed success/error/rate limit, timestamp, manual refresh. Not a continuous uptime monitor.
- Fade transition between tabs.
- Native Android home widget: add through launcher widget picker (VOID MAIL). Opens app and shows most recent server check; stores only status and timestamp, never addresses, credentials, message text or counts. Does not poll in background. Label follows device locale (English/Arabic).
- VIP: new informational screen; planned independent premium features, no payment, no gated existing mail access.

## Verification
Run existing GitHub workflow (analyze, test, debug APK). Three new controller tests use a fake repository and in-memory vault. Then manually check QR scan from another device, favorite toggling, theme persistence, warning/notification around expiry, server status with internet disabled, widget picker/launch/refresh, VIP page and Arabic RTL. Do not publish as a release until these checks succeed and upload signing is configured. Debug builds from separate cloud runners may have different signing keys; avoid uninstalling the old build until you no longer need its stored data.

No new Android permissions, no paid service, no additional mobile development tools required. QR dependency qr_flutter 4.1.0 installed by CI. No live service or Android compilation performed in the patch-authoring environment.
