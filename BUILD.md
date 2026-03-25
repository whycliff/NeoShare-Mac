# Build and Development Guide

## Quick Start

### Build
```bash
cd Neoshare-macOS
swift build -c release
```

### Run
```bash
swift run NeoShare
```

### Xcode (Recommended)
```bash
xcode-build-server
open -a Xcode .
```

## Project Setup

### Prerequisites
- Install Xcode 14.3+ from App Store
- Ensure Swift 5.9+ is available

### Create Xcode Project
If building from package, generate Xcode project:
```bash
swift package generate-xcodeproj
```

## Build Configurations

### Debug
```bash
swift build -c debug
# Output: .build/debug/NeoShare
```

### Release
```bash
swift build -c release
# Output: .build/release/NeoShare
```

## Package Management

### Update Dependencies
```bash
swift package update
```

### Resolve Dependencies
```bash
swift package resolve
```

## Code Organization

### Naming Conventions
- **Files**: PascalCase (e.g., `AppState.swift`)
- **Classes/Structs**: PascalCase (e.g., `SignalingClient`)
- **Functions**: camelCase (e.g., `startCapture()`)
- **Properties**: camelCase (e.g., `isCapturing`)

### Import Organization
```swift
import Foundation
import Combine
import SwiftUI
import AVFoundation
// Custom imports last
```

## Code Quality

### Logging
Use centralized Logger for consistency:
```swift
log.info("Screen capture started")
log.error("Failed to connect: \(error)")
```

### Error Handling
Prefer `Result<T, Error>` for async operations:
```swift
func capture() async -> Result<Void, CaptureError> {
    // Implementation
}
```

## Testing

### Run Tests
```bash
swift test
```

### Write Tests
Create test files in `Tests/` directory:
```swift
import XCTest
@testable import NeoShare

class PinResolverTests: XCTestCase {
    func testHexToPinConversion() {
        let ip = PinResolver.resolve(pin: "1A2B3C")
        XCTAssertEqual(ip, "26.43.60")
    }
}
```

## Debugging

### Enable Debug Logging
Set environment variable:
```bash
NEOSHARE_DEBUG=1 swift run NeoShare
```

### Lldb Debugging
```bash
swift build
lldb .build/debug/NeoShare
(lldb) run
```

## Performance Profiling

### Instruments
```bash
swift build
xcrun xctrace record --template 'System Trace' --output trace.trace .build/debug/NeoShare
open trace.trace  # Opens in Instruments.app
```

### Common Profiles
- **System Trace**: CPU, memory, disk I/O
- **Counters**: Real-time CPU/memory
- **Points of Interest**: Custom timing markers

## Deployment

### Code Signing (Development)
```bash
codesign -s - .build/release/NeoShare
```

### Code Signing (Distribution)
```bash
codesign -s "Developer ID Application: Your Name" \
  --options=runtime \
  .build/release/NeoShare
```

### Create DMG
```bash
hdiutil create -volname "NeoShare" \
  -srcfolder .build/release \
  -ov -format UDZO NeoShare.dmg
```

### Notarization
```bash
xcrun altool --notarize-app \
  -f NeoShare.dmg \
  -t osx \
  -u "your-apple-id@example.com" \
  -p "app-specific-password"
```

## Development Workflow

### Feature Branch
```bash
git checkout -b feature/your-feature
# Make changes
git commit -m "feat: your feature"
git push origin feature/your-feature
```

### Code Review Checklist
- [ ] Follows naming conventions
- [ ] Logging included
- [ ] Error handling complete
- [ ] No force unwraps (!) unless impossible
- [ ] Comments for complex logic
- [ ] No compiler warnings

## Common Tasks

### Add New Service
1. Create file in `Sources/NeoShare/Services/`
2. Conform to protocol if needed
3. Add to dependency injection (pass via init)
4. Add logging for major operations
5. Add tests in `Tests/`

### Add New View
1. Create file in `Sources/NeoShare/Views/`
2. Use `@EnvironmentObject` for `AppState`
3. Implement state updates via `appState.property = value`
4. Include preview for Xcode preview
5. Test navigation flow

### Add New Model
1. Create file in `Sources/NeoShare/Models/`
2. Confirm to `Codable` for JSON serialization
3. Add helper factory methods
4. Document properties

## Environment Variables

| Variable | Purpose | Example |
|----------|---------|---------|
| `NEOSHARE_DEBUG` | Enable debug logging | `1` |
| `NEOSHARE_DEVICE_IP` | Override device IP | `192.168.1.100` |
| `NEOSHARE_PORT` | WebSocket port | `8080` |
| `NEOSHARE_STUN` | STUN server override | `stun.example.com:3478` |

## Troubleshooting Builds

### Swift Compiler Error
```
error: failed to build module 'NeoShare'
```
Solution:
```bash
swift package clean
swift build
```

### Missing Framework
```
fatal error: 'CoreAudio/CoreAudio.h' file not found
```
Solution: Ensure you're on macOS 12+

### Permission Denied
```
error: Permission denied
```
Solution:
```bash
chmod +x .build/release/NeoShare
```

## Documentation

Update docs when:
- Adding new service
- Changing architecture
- Adding public API
- Changing build process

Keep in sync:
- README.md (end-user)
- TECHNOLOGIES.md (deeper technical design)
- Code comments (implementation details)

---

For more information, see [TECHNOLOGIES.md](TECHNOLOGIES.md) and [README.md](README.md)
