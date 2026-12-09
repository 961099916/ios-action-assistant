# SideStore：安装九夏（免费 Apple ID / Personal Team）

CI 产出的是**未签名** IPA。GitHub Actions **不需要**付费 Apple Developer Program，也**不需要**仓库里的证书 / provisioning secrets。SideStore（或 AltStore）在手机上用你的**免费 Apple ID** 重签并安装。

| Item | Value |
| :--- | :--- |
| App display name | 九夏 |
| Bundle ID | `com.jiuxialb.AiAssistant` |
| Scheme / product | `ActionAssistant` |
| Workflow | `.github/workflows/ios-sidestore-ipa.yml`（`iOS SideStore IPA`） |
| Artifact name | `jiuxia-sidestore-ipa` |
| IPA file | `Jiuxia-unsigned.ipa` |
| Release tag | `sidestore-ipa-latest` (create-or-update on every successful main / `workflow_dispatch` build) |
| Stable Release URL | https://github.com/961099916/ios-action-assistant/releases/download/sidestore-ipa-latest/Jiuxia-unsigned.ipa |
| Triggers | push / PR to `main`, `workflow_dispatch` (Release publish skips `pull_request`) |
| Local build | `scripts/ios/package-unsigned-ipa.sh` → `dist/ios/Jiuxia-unsigned.ipa` |

## Free / sideload path vs paid gap

**This path does not require a paid Apple account or CI signing secrets.**

What free Personal Team still imposes (Apple limits, not CI gaps):

- Profiles expire after about **7 days**. You must **refresh** (SideStore / AltStore) before expiry, or the app stops launching.
- About **3 active apps** per free account (SideStore itself counts as one).
- About **10 App IDs per week**.
- Entitlements such as HealthKit usually work for free development installs; rarer ones (e.g. time-sensitive notifications) may be stripped or unavailable on free teams — treat that as a possible free-path limitation, not a reason to put paid secrets in CI.

Paid Developer Program ($99/year) is **optional**: longer-lived profiles (~1 year), more app slots, TestFlight / App Store. Not assumed here.

## Download the IPA (preferred: Release URL)

Stable Release asset (refreshed whenever CI publishes on `main` or via **Run workflow**):

https://github.com/961099916/ios-action-assistant/releases/download/sidestore-ipa-latest/Jiuxia-unsigned.ipa

Release page: https://github.com/961099916/ios-action-assistant/releases/tag/sidestore-ipa-latest

This URL avoids hunting Actions artifacts. The repo is currently **private**, so the browser/`curl` download still needs a GitHub account with access (anonymous requests return 404). If the repo is made public later, the same URL becomes fully login-free.

1. Open the URL above while signed into GitHub (phone Safari or computer), or use `gh release download` below.
2. SideStore → **My Apps** → **+** → import `Jiuxia-unsigned.ipa` → Install (see below).

```bash
# Authenticated (works while the repo is private):
gh release download sidestore-ipa-latest -R 961099916/ios-action-assistant -p Jiuxia-unsigned.ipa

# Anonymous curl only works after the repo is public:
curl -L -o Jiuxia-unsigned.ipa \
  https://github.com/961099916/ios-action-assistant/releases/download/sidestore-ipa-latest/Jiuxia-unsigned.ipa
```

## Download from Actions (artifact; needs GitHub login)

1. Open the repo on GitHub → **Actions** → workflow **iOS SideStore IPA**.
2. Open a green run on `main`, or click **Run workflow** (`workflow_dispatch`) and wait for it to finish.
3. In the run summary → **Artifacts** → download **`jiuxia-sidestore-ipa`**.
4. Unzip the artifact if needed → you want **`Jiuxia-unsigned.ipa`**.
5. Get that file onto the iPhone (AirDrop, Files, iCloud Drive, Finder, etc.).

CLI alternative (needs `gh` auth):

```bash
gh run list --workflow=ios-sidestore-ipa.yml --branch main --limit 5
gh run download <run-id> -n jiuxia-sidestore-ipa
```

## Why SideStore (vs AltStore)

Prefer **SideStore** for the free path: after a **one-time computer** setup (pairing), refreshes are mostly **on-device** via SideStore’s WireGuard VPN — no Mac left running. AltStore also works but typically needs **AltServer on a computer** for refresh unless you use similar workarounds. Official SideStore overview: https://docs.sidestore.io/

## First-time SideStore (computer once)

1. On a Mac or PC, follow the current guide at https://sidestore.io (SideStore IPA + pairing file / Jitterbugpair or whatever the docs currently prescribe).
2. Install SideStore onto the iPhone with your **free Apple ID**.
3. On the phone: open SideStore, sign in with the **same** free Apple ID.
4. Enable the SideStore VPN / WireGuard profile when asked; leave it available for refresh.
5. Then import `Jiuxia-unsigned.ipa` (next section).

## Install 九夏 from the IPA

1. SideStore → **My Apps** → **+** → import `Jiuxia-unsigned.ipa` → Install.
2. If iOS asks, trust the developer under **Settings → General → VPN & Device Management**.
3. Launch **九夏**. Grant HealthKit / notification permissions when prompted (behavior is device-real; simulator fixtures are not this path).

CI never signs with your Apple ID. The runner builds with `CODE_SIGNING_ALLOWED=NO`; SideStore performs the free Personal Team re-sign on device.

## Auto-renewal / ~7-day refresh (required)

Free Personal Team signing lasts about **7 days**. Refresh before that or 九夏 (and SideStore) will fail to open.

### A. Built-in SideStore refresh (try first)

1. Keep SideStore’s **WireGuard / VPN** profile enabled (on-demand for Wi‑Fi is fine).
2. In SideStore, ensure background refresh is allowed (Settings → SideStore → Background App Refresh on).
3. Periodically open SideStore → **My Apps** → **Refresh All** (or refresh 九夏 + SideStore).

Background refresh is **not always reliable** on recent iOS versions; do not depend on it alone.

### B. Recommended: Shortcuts automation (more reliable)

Use this so refresh happens at least twice a week without remembering:

1. **Shortcuts** app → New Shortcut, e.g. name `SideStore Auto Refresh`.
2. Add action: **SideStore → Refresh All Apps** (run it twice in the same shortcut if single runs time out; optional Wait ~20s between).
3. Test with Play while on Wi‑Fi with the SideStore VPN up.
4. **Automation** tab → **+** → Time of Day → pick a quiet hour → **Weekly** with at least two days (e.g. Wednesday + Saturday) → **Run Immediately**.
5. Attach the `SideStore Auto Refresh` shortcut.

Requirements when the automation runs: device unlocked or able to run the shortcut, Wi‑Fi, SideStore VPN available, pairing file still valid (re-pair if SideStore docs say so after major iOS updates).

### C. Manual fallback

Before day 7: open SideStore → Refresh All. If SideStore itself expired, use a computer again per https://sidestore.io to reinstall/refresh SideStore, then re-import or refresh 九夏.

## AltStore (optional)

Same unsigned IPA works. Install via AltStore → My Apps → +. Refresh with AltServer on a computer (or AltStore’s documented refresh path). Free-account 7-day / 3-app limits are the same.

## Local unsigned build (optional)

On a Mac with Xcode:

```bash
scripts/ios/package-unsigned-ipa.sh
# → dist/ios/Jiuxia-unsigned.ipa
```

No Development Team needed for this script; SideStore still re-signs on device.
