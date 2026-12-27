# LG Magic Remote (Flutter)

A digital replacement for the LG Magic Remote built for **LG NanoCell 4K UHD (webOS)** TVs over local Wi-Fi—focused on a responsive multi-touch **touchpad cursor**, **tactile scroll wheel**, and essential hardware controls.

## Features

- **Magic Remote Touchpad & Scroll Wheel**
  - 1-finger drag → 60 Hz coalesced pointer movement with speed-based acceleration
  - 1-finger tap → click (`OK` / select)
  - 2-finger vertical drag & right-edge tactile **Scroll Wheel Rail** → smooth scrolling with haptic detents
- **Direct LG webOS LAN Control (No Cloud / No IR)**
  - Connects over `wss://<TV_IP>:3001` (with TV-scoped self-signed TLS trust) and automatically falls back to `ws://<TV_IP>:3000`
  - Auto-discovers LG webOS TVs on Wi-Fi via **SSDP / UPnP** (`239.255.255.250:1900`), plus manual IP entry
  - Stores the webOS `client-key` locally after first-time pairing so reconnects are instant
  - Optional **Wake-on-LAN** support when your TV's MAC address is saved
- **Essential Control Deck**
  - `Back`, `Home`, `Exit`, `Vol -`, `Mute`, `Vol +`, and `Power Off` (with confirmation)
- **Built-in Mock LG NanoCell 4K TV Simulator**
  - Test every gesture, cursor position, scroll offset, volume state, and inspect live raw `SSAP` JSON + `POINTER` wire frames without needing a TV nearby

## LG TV Setup

1. Connect your phone and LG NanoCell TV to the **same Wi-Fi network**.
2. On your LG TV, check:
   - **Settings → General → External Devices → TV On With Mobile** (enable *Turn on via Wi-Fi*)
   - On older webOS versions: **Settings → Network → LG Connect Apps** → **On**
3. Open the app, scan Wi-Fi (or enter your TV's IP from *Settings → Network → Wi-Fi Connection*), and tap **Accept** on the TV prompt with your physical remote once.

## Running Locally

```bash
flutter pub get
flutter test
flutter run
```

To build a release Android APK for your phone:

```bash
flutter build apk --release
```
