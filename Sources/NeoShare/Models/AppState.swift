import Foundation
import Combine

/// Active mode for the application
enum ActiveMode: String, Codable {
    case cast = "cast"          // Stream Mac screen to Android
    case desktopSync = "desktop" // Receive Android screen on Mac
    case airPlay = "airplay"    // Stream using AirPlay transport
}

/// Connection status
enum StatusType: String, Codable {
    case disconnected = "disconnected"
    case connecting = "connecting"
    case authenticated = "authenticated"
    case warning = "warning"
}

/// Video quality presets
enum CastQualityPreset: String, Codable, CaseIterable {
    case low = "low"           // 720p, 5 Mbps
    case medium = "medium"     // 1080p, 10 Mbps
    case high = "high"         // 1440p, 20 Mbps
    case ultra = "ultra"       // 4K, 40 Mbps
}

/// Audio input source
enum AudioSource: String, Codable {
    case systemAudio = "system"
    case microphone = "mic"
    case both = "both"
    case videoOnly = "video"
}

/// Central application state using Combine
class AppState: ObservableObject {
    @Published var currentPin: String?
    @Published var isAuthenticated = false
    @Published var shouldReconnect = false
    @Published var currentStep = 1 // 1: PIN, 2: Mode, 3: Active
    @Published var activeMode: ActiveMode?
    @Published var statusText = "Disconnected"
    @Published var statusType: StatusType = .disconnected
    @Published var isCasting = false
    @Published var isDesktopSyncActive = false
    @Published var isAirPlayActive = false
    @Published var hasSystemAudio = false
    @Published var hasMicrophone = true
    @Published var wifiSSID = "SSID"
    @Published var localIpAddress: String?
    @Published var castQuality: CastQualityPreset = .high
    @Published var selectedAudioSource: AudioSource = .both
    @Published var deviceIpAddress: String?
    @Published var connectionError: String?
    @Published var masterVolume: Float = 0.8
    @Published var airPlayStatus = "Idle"
    
    init() {}
}
