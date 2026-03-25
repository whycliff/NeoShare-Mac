import SwiftUI

struct CastingView: View {
    @EnvironmentObject var appState: AppState
    @StateObject private var castSession = CastSessionManager()
    
    var body: some View {
        NeoShareCard {
            VStack(spacing: 0) {
                HStack(spacing: 12) {
                    Button("← Back") {
                        castSession.stop()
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
                        castQualityCard
                        audioSourceCard

                        HStack(spacing: 15) {
                            Button("Start Casting") {
                                startCasting()
                            }
                            .frame(minWidth: 150)
                            .buttonStyle(NeoSharePrimaryButtonStyle())
                            .hoverLift()

                            Button("Stop Casting") {
                                stopCasting()
                            }
                            .frame(minWidth: 150)
                            .buttonStyle(NeoShareDangerButtonStyle())
                            .hoverLift()
                        }

                        if let error = castSession.lastError {
                            Text(error)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.red)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        if appState.selectedAudioSource == .videoOnly {
                            HStack {
                                Text("Info: Video Only")
                                    .font(.system(size: 13))
                                    .foregroundColor(Color.yellow)
                                Spacer()
                            }
                            .padding(10)
                            .background(Color.gray.opacity(0.2))
                            .overlay(alignment: .leading) {
                                Rectangle()
                                    .fill(NeoShareTheme.mutedText)
                                    .frame(width: 4)
                            }
                            .cornerRadius(4)
                        }
                    }

                    previewPanel
                        .frame(width: 400)
                }
            }
        }
    }

    private var castQualityCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Video Quality:")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(NeoShareTheme.textPrimary)

            qualityRadio(label: "Low (720p, lower bandwidth)", preset: .low)
            qualityRadio(label: "Medium (1080p)", preset: .medium)
            qualityRadio(label: "High (up to 4K, H.264)", preset: .high)

            Text("Uses H.264 for sharper fullscreen text. Falls back to VP8 if H.264 encoder is unavailable.")
                .font(.system(size: 12))
                .foregroundColor(NeoShareTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(20)
        .background(Color.white.opacity(0.05))
        .cornerRadius(12)
    }

    private var audioSourceCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Audio Source:")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(NeoShareTheme.textPrimary)

            audioRadio(label: "System Audio", source: .systemAudio)
            audioRadio(label: "Microphone Only", source: .microphone)
            audioRadio(label: "Both (System + Mic)", source: .both)
            audioRadio(label: "Video Only", source: .videoOnly)
        }
        .padding(20)
        .background(Color.white.opacity(0.05))
        .cornerRadius(12)
    }

    private var previewPanel: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Local Preview")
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
                    Image(systemName: "display")
                        .font(.system(size: 42, weight: .light))
                        .foregroundColor(.gray.opacity(0.8))
                }
                .cornerRadius(8)
        }
        .padding(12)
        .background(Color.black)
        .cornerRadius(8)
        .frame(minWidth: 300)
    }

    private func qualityRadio(label: String, preset: CastQualityPreset) -> some View {
        Button {
            appState.castQuality = preset
        } label: {
            HStack {
                Image(systemName: appState.castQuality == preset ? "largecircle.fill.circle" : "circle")
                    .font(.system(size: 13))
                Text(label)
                    .font(.system(size: 14))
                Spacer()
            }
            .foregroundColor(NeoShareTheme.textPrimary)
            .padding(.vertical, 6)
        }
        .buttonStyle(.plain)
    }

    private func audioRadio(label: String, source: AudioSource) -> some View {
        Button {
            appState.selectedAudioSource = source
        } label: {
            HStack {
                Image(systemName: appState.selectedAudioSource == source ? "largecircle.fill.circle" : "circle")
                    .font(.system(size: 13))
                Text(label)
                    .font(.system(size: 14))
                Spacer()
            }
            .foregroundColor(NeoShareTheme.textPrimary)
            .padding(.vertical, 6)
        }
        .buttonStyle(.plain)
    }
    
    private func stopCasting() {
        castSession.stop()
        appState.isCasting = false
        appState.statusText = "Disconnected"
        appState.statusType = .disconnected
        appState.currentStep = 2
    }

    private func startCasting() {
        let ip = ProcessInfo.processInfo.environment["NEOSHARE_DEVICE_IP"] ?? appState.deviceIpAddress

        guard let targetIp = ip, !targetIp.isEmpty else {
            appState.statusText = "Missing target IP"
            appState.statusType = .warning
            return
        }

        appState.statusText = "Connecting..."
        appState.statusType = .connecting

        Task {
            let started = await castSession.start(
                targetIp: targetIp,
                pin: appState.currentPin,
                audioSource: appState.selectedAudioSource
            )

            await MainActor.run {
                appState.isCasting = started
                appState.statusText = started ? castSession.statusText : (castSession.lastError ?? "Failed")
                appState.statusType = started ? .authenticated : .warning
            }
        }
    }
}

#Preview {
    CastingView()
        .environmentObject(AppState())
}
