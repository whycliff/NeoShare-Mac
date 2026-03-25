# NeoShare macOS

A native macOS application for screen casting to Android devices using WebRTC and PIN-based authentication.

## Features

- 🔐 **Secure PIN-based connection** — 6, 8, or 10 character hex PINs resolve to device IP addresses
- 🖥️ **Screen Casting** — Cast your macOS desktop to an Android device in real-time via WebRTC
- 📱 **Desktop Sync** — Receive and display an Android device's screen on your Mac
- 🎵 **Flexible audio** — System Audio, Microphone, Both, or Video Only
- 🎤 **Microphone support** — Capture voice and commentary
- 🎚️ **Audio mixing** — System audio + Microphone combined into a single stream
- 📶 **WiFi network detection** — Shows current WiFi network SSID
- 🔄 **Auto-reconnection** — Reconnects during initial connection phase
- ⛶ **Fullscreen mode** — Toggle fullscreen for video preview/remote display
- 💫 **Native macOS UI** — SwiftUI with dark theme matching Windows version
- 📡 **AirPlay sender mode** — Discover and connect to `NeoShare Receiver` (from `neoshare_multi_platform-main`)

## Requirements

- **macOS 12.0** or later
- **Swift 5.9+**
- Network connection to target Android device on the same WiFi

## How It Works

1. **PIN Entry** → Convert hex PIN (6/8/10 chars) to Android device IP address
2. **Mode Selection** → Choose between Cast (send Mac screen) or Desktop Sync (receive Android screen)
3. **WebSocket Signaling** → Establish secure peer connection with Android device
4. **WebRTC Streaming** → Real-time encrypted peer-to-peer video and audio
5. **Display/Capture** → Hardware-accelerated encoding and decoding

## Project Structure

```
Neoshare-macOS/
├── Package.swift                    # SPM manifest
├── Info.plist                       # App configuration
├── Sources/NeoShare/
│   ├── NeoShareApp.swift            # App entry point
│   ├── Views/
│   │   ├── ContentView.swift        # Main navigation container
│   │   ├── PINInputView.swift       # PIN entry screen
│   │   ├── ModeSelectionView.swift  # Mode selection (Cast/Sync)
│   │   ├── CastingView.swift        # Screen casting UI
│   │   └── DesktopSyncView.swift    # Remote display UI
│   ├── Models/
│   │   ├── AppState.swift           # Centralized app state (Combine)
│   │   └── SignalingMessage.swift   # WebSocket message types
│   ├── Services/
│   │   ├── PinResolver.swift        # Hex PIN → IP address resolution
│   │   ├── NetworkService.swift     # WiFi SSID & IP detection
│   │   ├── SignalingClient.swift    # WebSocket signaling
│   │   ├── ScreenCaptureService.swift # macOS screen capture (AVFoundation)
│   │   ├── AudioCaptureService.swift  # System + Mic audio capture
│   │   └── WebRtcService.swift      # WebRTC peer connections
│   └── Utils/
│       └── Logger.swift             # Unified logging
└── Assets/                          # App icons and resources

```

## Technology Stack

| Component | Technology | Purpose |
|-----------|-----------|---------|
| **UI Framework** | SwiftUI + AppKit | Native macOS UI, dark theme, fullscreen |
| **WebRTC** | libwebrtc (with Swift wrapper) | Peer connections, SDP/ICE, media streaming |
| **Signaling** | URLSession WebSocket | Native .NET WebSocket for signaling |
| **Screen Capture** | AVCaptureScreenInput + VideoToolbox | GPU-accelerated screen capture & H.264 encoding |
| **Audio Capture** | AVAudioEngine + CoreAudio | System audio loopback, microphone, mixing |
| **Networking** | Network framework + CoreWLAN | WiFi detection, IP address resolution |
| **State Management** | Combine (@Published) | Observable state synchronization |
| **Serialization** | Codable (built-in) | JSON signaling message format |

## Building from Source

### Prerequisites

1. Install **Xcode 14.3+** from App Store
2. Ensure **macOS 12+** is installed

### Build Steps

1. Clone the repository:
   ```bash
   git clone https://github.com/yourusername/Neoshare-macOS.git
   cd Neoshare-macOS
   ```

2. Open in Xcode:
   ```bash
   open Neoshare-macOS.xcodeproj
   ```

3. Build:
   ```bash
   swift build -c release
   ```

4. Run:
   ```bash
   swift run NeoShare
   ```

## Running the App

### From Xcode
1. Select the `NeoShare` scheme
2. Choose your Mac as the target
3. Press Cmd+R to build and run

### From Command Line
```bash
swift run NeoShare
```

## AirPlay Sender to `neoshare_multi_platform-main`

1. Start `neoshare_multi_platform-main` on the receiver machine.
2. Ensure `uxplay` is installed on receiver machine:
   ```bash
   brew install uxplay
   ```
3. In NeoShare macOS, select `AirPlay` mode and discover devices.
4. Select `NeoShare Receiver`.
5. Use `Open Screen Mirroring` or `Open Sound Output` in-app action to route playback.

### Android Receiver Note

If `neoshare_multi_platform-main` is running on an Android device, use **Screen Cast mode (WebRTC)** in NeoShare macOS.
AirPlay receiver mode is not the transport for Android receivers in this project path.

## Audio Setup

### System Audio Capture
NeoShare can capture system audio using one of these methods:

#### Option 1: BlackHole (Recommended)
1. Download and install **BlackHole** (https://github.com/ExistentialAudio/BlackHole)
2. In System Preferences → Sound, set output to BlackHole
3. NeoShare will automatically detect and use it

#### Option 2: Manual Audio Device Selection
- Select your audio device in NeoShare settings
- Audio will be routed through selected device

### Microphone
- Automatic detection of connected microphones
- Volume control in Casting view
- Mix with system audio or use separately

## Screen Recording Permission

macOS requires explicit permission to record the screen:

1. First run of NeoShare will prompt for permission
2. Go to **System Preferences** → **Security & Privacy** → **Screen Recording**
3. Add NeoShare to the allowed apps list

## WebRTC Integration

The `WebRtcService` is designed as a placeholder for WebRTC library integration. To fully enable WebRTC:

### Option 1: swift-webrtc (Recommended)
```swift
// Add to Package.swift dependencies
.package(url: "https://github.com/stasel/WebRTC.git", branch: "master")
```

### Option 2: Objective-C Bridge
Use WebRTC framework with Objective-C interoperability

### Option 3: Server-based Proxy
Route media through a WebRTC signaling server

## Troubleshooting

### Screen Recording Permission Issues
- Ensure NeoShare is added to System Preferences → Security & Privacy → Screen Recording
- Restart the app after adding permission

### Audio Not Captured
- Check audio device selection in app settings
- Verify microphone access is granted in System Preferences
- Install BlackHole for system audio capture

### WiFi SSID Not Detected
- Enable Location Services for NeoShare
- Check WiFi connection status
- Verify proper CoreWLAN framework integration

### Connection Issues
- Ensure both devices are on same WiFi network
- Check firewall settings allow WebRTC
- Verify PIN is correctly entered

## Version

- **Version**: 1.0.0
- **Build**: macOS 12.0+
- **Status**: Development

## Contributing

Contributions are welcome! Please:
1. Fork the repository
2. Create a feature branch
3. Commit your changes
4. Push and open a Pull Request

## License

NeoShare is licensed under the MIT License. See [LICENSE](LICENSE) file for details.

## Related Projects

- [NeoShare-DotNet](https://github.com/yourusername/Neoshare-DotNet) - Windows version
- [NeoShare-Android](link) - Android client application

## Support

For issues, questions, or suggestions, please open an issue on GitHub.

---

**Made with ❤️ for seamless screen sharing across platforms**
# NeoShare-Mac
