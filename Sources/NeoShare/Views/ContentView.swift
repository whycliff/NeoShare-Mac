import SwiftUI
import AppKit

final class NeoShareAppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)

        if let iconImage = NSImage(named: "icon") {
            NSApp.applicationIconImage = iconImage
        }

        // Ensure the first SwiftUI window becomes key and visible when launched from CLI.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            NSApp.windows.first?.makeKeyAndOrderFront(nil)
        }
    }
}

@main
struct NeoShareApp: App {
    @NSApplicationDelegateAdaptor(NeoShareAppDelegate.self) private var appDelegate
    @StateObject private var appState = AppState()
    @StateObject private var networkService = NetworkService()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .environmentObject(networkService)
                .preferredColorScheme(.dark)
        }
        .windowStyle(.hiddenTitleBar)
    }
}

// MARK: - Content View (Main Navigation)

struct ContentView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var networkService: NetworkService
    
    var body: some View {
        ZStack {
            NeoShareTheme.pageBg
                .ignoresSafeArea()

            VStack {
                ZStack(alignment: .topTrailing) {
                    Group {
                        switch appState.currentStep {
                        case 1:
                            PINInputView()
                        case 2:
                            ModeSelectionView()
                        case 3:
                            if appState.activeMode == .cast {
                                CastingView()
                            } else if appState.activeMode == .airPlay {
                                AirPlayView()
                            } else {
                                DesktopSyncView()
                            }
                        default:
                            PINInputView()
                        }
                    }

                    if appState.currentStep > 1 {
                        Button("Disconnect") {
                            resetToDisconnected()
                        }
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(NeoShareTheme.disconnectRed)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color(red: 200.0 / 255.0, green: 35.0 / 255.0, blue: 51.0 / 255.0), lineWidth: 2)
                        )
                        .cornerRadius(8)
                        .hoverLift()
                        .padding(.top, 20)
                        .padding(.trailing, 20)
                    }
                }
            }
            .padding(32)
        }
        .frame(minWidth: 800, minHeight: 600)
        .onAppear {
            appState.wifiSSID = networkService.currentWiFiSSID
            appState.localIpAddress = networkService.localIpAddress
        }
        .onReceive(networkService.$currentWiFiSSID) { ssid in
            appState.wifiSSID = ssid
        }
        .onReceive(networkService.$localIpAddress) { ip in
            appState.localIpAddress = ip
        }
    }

    private func resetToDisconnected() {
        appState.currentStep = 1
        appState.activeMode = nil
        appState.isAuthenticated = false
        appState.isCasting = false
        appState.isDesktopSyncActive = false
        appState.isAirPlayActive = false
        appState.statusText = "Disconnected"
        appState.statusType = .disconnected
        appState.airPlayStatus = "Idle"
    }
}

#Preview {
    ContentView()
        .environmentObject(AppState())
        .environmentObject(NetworkService())
}
