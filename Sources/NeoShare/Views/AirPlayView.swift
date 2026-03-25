import SwiftUI

struct AirPlayView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var airPlayService = AirPlayService()

    var body: some View {
        NeoShareCard {
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    Button("← Back") {
                        appState.currentStep = 2
                    }
                    .buttonStyle(NeoShareBackButtonStyle())
                    .hoverLift()

                    NeoShareLogo(size: 20)

                    Spacer()

                    WiFiBadge(ssid: appState.wifiSSID)
                }
                .padding(.bottom, 30)

                HStack(alignment: .top, spacing: 20) {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("AirPlay Devices")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(NeoShareTheme.textPrimary)

                        HStack(spacing: 12) {
                            Button(airPlayService.isDiscovering ? "Discovering..." : "Discover") {
                                airPlayService.startDiscovery()
                            }
                            .buttonStyle(NeoSharePrimaryButtonStyle())
                            .disabled(airPlayService.isDiscovering)

                            Button("Stop") {
                                airPlayService.stopDiscovery()
                            }
                            .buttonStyle(NeoShareDangerButtonStyle())

                            Button("Disconnect") {
                                airPlayService.disconnect()
                                appState.isAirPlayActive = false
                                appState.airPlayStatus = "Disconnected"
                            }
                            .buttonStyle(NeoShareBackButtonStyle())
                        }

                        HStack(spacing: 12) {
                            Button("Open Screen Mirroring") {
                                let opened = airPlayService.openScreenMirroringSettings()
                                if opened {
                                    appState.airPlayStatus = "Opened Display settings. Select NeoShare Receiver in Screen Mirroring."
                                } else {
                                    appState.airPlayStatus = "Could not open Display settings."
                                }
                            }
                            .buttonStyle(NeoSharePrimaryButtonStyle())

                            Button("Open Sound Output") {
                                let opened = airPlayService.openSoundOutputSettings()
                                if opened {
                                    appState.airPlayStatus = "Opened Sound settings. Select NeoShare Receiver output."
                                } else {
                                    appState.airPlayStatus = "Could not open Sound settings."
                                }
                            }
                            .buttonStyle(NeoShareBackButtonStyle())
                        }

                        Text(airPlayService.statusText)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(NeoShareTheme.textSecondary)

                        Text(appState.airPlayStatus)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(NeoShareTheme.mutedText)
                            .fixedSize(horizontal: false, vertical: true)

                        Text("Tip: AirPlay mode is for AirPlay-capable receivers (Apple TV/macOS receiver). If your receiver is Android running neoshare_multi_platform-main, use Screen Cast mode (WebRTC) instead.")
                            .font(.system(size: 12))
                            .foregroundColor(NeoShareTheme.mutedText)
                            .fixedSize(horizontal: false, vertical: true)

                        Button("Switch To Screen Cast (Android)") {
                            appState.activeMode = .cast
                            appState.statusText = "Ready for WebRTC cast"
                            appState.statusType = .connecting
                        }
                        .buttonStyle(NeoShareBackButtonStyle())
                        .hoverLift()
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    VStack(alignment: .leading, spacing: 10) {
                        if airPlayService.devices.isEmpty {
                            Text("No AirPlay receivers discovered")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(NeoShareTheme.mutedText)
                                .padding(.top, 12)
                        } else {
                            ForEach(airPlayService.devices) { device in
                                Button {
                                    airPlayService.connect(to: device)
                                    appState.isAirPlayActive = true
                                    appState.statusType = .authenticated
                                    appState.statusText = "AirPlay Connected"
                                    appState.airPlayStatus = "Connected to \(device.name)"
                                } label: {
                                    HStack {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(device.name)
                                                .font(.system(size: 14, weight: .semibold))
                                                .foregroundColor(NeoShareTheme.textPrimary)

                                            Text(device.host ?? "Unresolved host")
                                                .font(.system(size: 12))
                                                .foregroundColor(NeoShareTheme.textSecondary)
                                        }

                                        Spacer()

                                        Text(device.serviceType.contains("raop") ? "Audio" : "Video")
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundColor(NeoShareTheme.textSecondary)
                                    }
                                    .padding(12)
                                    .background(NeoShareTheme.cardOverlay)
                                    .cornerRadius(8)
                                }
                                .buttonStyle(.plain)
                                .hoverLift()
                            }
                        }
                    }
                    .frame(width: 420)
                }
            }
        }
        .onAppear {
            airPlayService.startDiscovery()
        }
        .onDisappear {
            airPlayService.stopDiscovery()
        }
    }
}

#Preview {
    AirPlayView()
        .environmentObject(AppState())
}
