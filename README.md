# paseo-fdroid-repo

A custom F-Droid repository that serves **GMS-free builds of Paseo** (`sh.paseo`),
so the app installs and runs on **Sailfish OS App Support (Alien Dalvik)** and other
devices without Google Play services — the official build crashes there with
missing GMS classes (expo-notifications/FCM).

The GMS-free variant is built from a fork of [`getpaseo/paseo`](https://github.com/getpaseo/paseo)
with `PASEO_FDROID_BUILD=1`, which strips `expo-notifications`, `expo-camera` and the
dev-client modules from Android autolinking and drops `google-services.json`
(see `packages/app/app.config.js` and `packages/app/plugins/with-fdroid-autolinking.js`
in the upstream repo). Without GMS there is no background push; live updates while
the app runs come over the daemon WebSocket subscription.

## Layout

| Path | Purpose |
|---|---|
| `config.yml` | fdroidserver config (gitignored; real one has the keystore password) |
| `config.example.yml` | template to copy from |
| `keystore.p12` | repo index signing key (gitignored, keep secret, never lose it) |
| `.keystore-password` | keystore password (gitignored) |
| `metadata/sh.paseo.yml` | app metadata shown in the F-Droid client |
| `repo/` | APKs + generated index (`index-v1.json`, `index.jar`, …) — this is what GitHub Pages serves |
| `scripts/build-apks.sh` | builds one APK per ABI from a Paseo fork into `repo/` |
| `scripts/update-repo.sh` | runs `fdroid update` and prints the add-repo URL |
| `scripts/print-url.sh` | prints repo URL + signing-cert fingerprint |

## One-time setup

1. Fork `getpaseo/paseo` on GitHub (your own fork is where builds run from).
2. Push **this folder** as its own GitHub repo: `github.com/plotters/paseo-fdroid`.
3. In that repo's settings, enable **Pages → deploy from branch, root** (or `/docs` and adjust
   `serverwebroot` in `config.yml` accordingly).
4. The Pages URL is already set in `config.yml`:
   `repo_url: "https://plotters.github.io/paseo-fdroid/repo"`
5. Keep `config.yml`, `keystore.p12`, `.keystore-password` out of git (already in `.gitignore`).
   If you automate with GitHub Actions, put the password in repo secrets instead.

## Building and publishing an APK

```bash
# on a machine with JDK 17+, Android SDK/NDK and Node 22+
PASEO_SRC=/path/to/your/paseo-fork ./scripts/build-apks.sh        # x86_64 + arm64-v8a
./scripts/update-repo.sh                                            # index + sign (needs: pip install fdroidserver)
# commit and push repo → Pages serves the updated repo
```

`ABIS="x86_64"` = Sailfish OS **emulator**; `ABIS="arm64-v8a"` = Jolla phone.
APK names are `sh.paseo_<versionCode>_<abi>.apk`; the per-ABI versionCode suffix
is added by the upstream `with-fdroid-autolinking` plugin, so both ABIs coexist.

## Building with GitHub Actions (CI)

`.github/workflows/build.yml` builds the APKs from `getpaseo/paseo` (or a fork via the
`paseo_repo`/`paseo_ref` inputs), signs them with the APK release key, then runs
fdroidserver to index/sign the repo and pushes `repo/` back to `main`. It runs
weekly (Mondays 06:00 UTC) and on demand via **Actions → build-paseo-fdroid → Run workflow**.

One-time setup (already applied to this repo):

- Secrets: `FDROID_KEYSTORE_B64` + `FDROID_KEYSTORE_PASS` (repo index signing key),
  `APK_KEYSTORE_B64` + `APK_KEYSTORE_PASS` + `APK_KEY_ALIAS` + `APK_KEY_PASS`
  (APK release key — keep it forever, or F-Droid clients will refuse updates).
- Repo setting: Actions workflow permissions = read/write.

Both keystores also exist locally (`keystore.p12`, `paseo-apk.keystore`, both gitignored) —
back them up; they are the only copies of the signing keys.

## The add-repo URL

```
https://plotters.github.io/paseo-fdroid/repo?fingerprint=C79A09BDBF5A4D710E0DF0BC09CF6E157BA1A23885CF225D6EE72FCED16530AD
```

(`./scripts/print-url.sh` regenerates it from your keystore.) Opening this URL on an
Android device with F-Droid installed prompts to add the repository; in the F-Droid app
you can also add it manually under **Settings → Repositories → +** and confirm the
fingerprint matches.

## Installing on Sailfish OS

F-Droid can also be installed via the Jolla App Store. In most cases step 1 is not needed!

1. Install the F-Droid client itself under App Support (it needs no GMS). Download
   `F-Droid.apk` from <https://f-droid.org> in the Sailfish browser, then on the phone:
   `devel-su pkcon install-local /path/to/F-Droid.apk`
2. Open F-Droid → **Settings → Repositories → +** → paste the add-repo URL above
   (the Sailfish browser cannot hand links off to Android apps, so paste manually
   rather than opening the link).
3. Confirm the fingerprint matches, enable the repo.
4. Search **Paseo** → **Install**. Updates arrive automatically through the repo.

Without F-Droid, `devel-su pkcon install-local sh.paseo_<versionCode>_<abi>.apk` works
too, but gives you no updates.

## Notes

- Sign every APK update with the same key, or F-Droid will refuse to update.
- The repo signing key (`keystore.p12`) signs only the index; if you lose it, clients
  will not trust new indexes — keep a backup.
- For the *official* F-Droid repo instead, submit `metadata/sh.paseo.yml` (with the
  upstream `Build:` blocks from `getpaseo/paseo`) to `fdroid/fdroiddata`.
