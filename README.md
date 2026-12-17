# ACinema — Family Home Streaming App for Android TV

A private, Netflix-inspired Flutter app built for your family TV (Android TV, Google TV, Fire TV, plus Android phones/tablets and Web).

## Features
- **Android TV / Remote-First UI**: Full D-pad navigation with scale & glow focus highlights, Android TV Leanback launcher support, and dark cinema theme.
- **Family Profiles ("Who's Watching?")**: Separate **My List** and **Continue Watching** progress for every family member, plus **Kids Mode** filtering and profile creation/management.
- **Built-in Free Open Cinema Catalog**: Ready to test immediately with legal open-source Blender films & multi-season showcase series.
- **Home Media Server Support**:
  - **Home PC Server (included)**: Stream your own movie & TV show folders over home Wi-Fi using the included zero-dependency Python script (`server/acinema_server.py`).
  - **Jellyfin Server**: Sign in with username/password or API key to browse your family Jellyfin library (Movies, Series, Seasons & Episodes).
- **Remote-Friendly Video Player**:
  - `OK` / `Play-Pause`: Play or Pause
  - `Left` / `Right`: Skip `-10s` / `+10s`
  - `Up` / `Down`: Show controls
  - Auto-saves resume timestamp every 5 seconds, keeps TV awake (`wakelock_plus`), and offers **Up Next** for series episodes.

---

## 1. Stream Your Own Movies from a Home PC (No Extra Software Needed)

Put your family `.mp4`, `.m4v`, `.mkv`, or `.webm` files in a folder (subfolders with multiple episodes automatically appear as TV Series, and optional `poster.jpg` files are used as cover art), then run:

```powershell
python server/acinema_server.py "C:\Users\YourName\Videos"
```

It will print a local address such as `http://192.168.1.50:8080`.
On your TV inside **ACinema**:
1. Open **Home Server** in the left sidebar.
2. Select **Home PC Server (JSON)**.
3. Enter `http://192.168.1.50:8080` and press **Save & Connect**.

*(You can also choose **Jellyfin Server** if you already run Jellyfin at home.)*

---

## 2. Build & Install on Android TV / Google TV / Fire TV

Build a release APK:

```powershell
flutter build apk --release
```

The APK will be generated at:
`build/app/outputs/flutter-apk/app-release.apk`

Install it on your TV using either:
- **ADB over Wi-Fi**:
  ```powershell
  adb connect <TV-IP-ADDRESS>:5555
  adb install -r build/app/outputs/flutter-apk/app-release.apk
  ```
- **USB drive / Send Files to TV**: Copy `app-release.apk` to your TV and install it with a file manager.

Because `LEANBACK_LAUNCHER` and `tv_banner.xml` are configured in `AndroidManifest.xml`, **ACinema** will appear right on your TV's app row!
