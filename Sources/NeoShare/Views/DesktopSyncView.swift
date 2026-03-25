import SwiftUI

struct DesktopSyncView: View {
    @EnvironmentObject var appState: AppState
    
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
                    VStack(alignment: .leading, spacing: 20) {
                        Text("Ready to request")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(NeoShareTheme.mutedText)

                        HStack(spacing: 15) {
                            Button("Start") {
                                appState.isDesktopSyncActive = true
                                appState.statusText = "Receiving"
                                appState.statusType = .authenticated
                            }
                            .frame(minWidth: 150)
                            .buttonStyle(NeoSharePrimaryButtonStyle())
                            .hoverLift()

                            Button("Stop") {
                                stopSync()
                            }
                            .frame(minWidth: 150)
                            .buttonStyle(NeoShareDangerButtonStyle())
                            .hoverLift()
                        }
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("Android Screen")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(NeoShareTheme.textPrimary)
                            Spacer()
                            Button("⛶ Fullscreen") {}
                                .font(.system(size: 12))
                                .foregroundColor(Color(red: 228.0 / 255.0, green: 228.0 / 255.0, blue: 228.0 / 255.0))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color(red: 58.0 / 255.0, green: 58.0 / 255.0, blue: 78.0 / 255.0))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 6)
                                        .stroke(Color(red: 74.0 / 255.0, green: 74.0 / 255.0, blue: 94.0 / 255.0), lineWidth: 2)
                                )
                                .cornerRadius(6)
                                .hoverLift()
                        }

                        Rectangle()
                            .fill(Color.black)
                            .frame(maxWidth: .infinity, minHeight: 260, maxHeight: 500)
                            .overlay {
                                Image(systemName: "iphone.rear.camera")
                                    .font(.system(size: 42, weight: .light))
                                    .foregroundColor(.gray.opacity(0.8))
                            }
                            .cornerRadius(8)
                    }
                    .padding(12)
                    .background(Color.black)
                    .cornerRadius(8)
                    .frame(width: 400)
                    .frame(minWidth: 300)
                }
            }
        }
    }
    
    private func stopSync() {
        appState.isDesktopSyncActive = false
        appState.statusText = "Disconnected"
        appState.statusType = .disconnected
        appState.currentStep = 2
    }
}

#Preview {
    DesktopSyncView()
        .environmentObject(AppState())
}
