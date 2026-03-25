import SwiftUI

struct ModeSelectionView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedMode: ActiveMode?
    
    var body: some View {
        NeoShareCard {
            VStack(spacing: 0) {
                HStack {
                    NeoShareLogo(size: 20)
                    Spacer()
                    WiFiBadge(ssid: appState.wifiSSID)
                }
                .padding(.bottom, 40)

                HStack(spacing: 16) {
                    modeButton(icon: "📺", title: "Screen Cast", mode: .cast)
                    modeButton(icon: "🔄", title: "Desktop Sync", mode: .desktopSync)
                    modeButton(icon: "📡", title: "AirPlay", mode: .airPlay)
                }
            }
        }
    }

    private func modeButton(icon: String, title: String, mode: ActiveMode) -> some View {
        Button {
            selectedMode = mode
            continueToActive()
        } label: {
            VStack(spacing: 12) {
                Text(icon)
                    .font(.system(size: 40))
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(NeoShareTheme.textPrimary)
            }
            .frame(maxWidth: .infinity, minHeight: 120)
            .padding(.vertical, 12)
            .background(selectedMode == mode ? NeoShareTheme.modeHover : NeoShareTheme.cardOverlay)
            .cornerRadius(12)
        }
        .buttonStyle(.plain)
        .hoverLift()
    }
    
    private func goBack() {
        appState.currentStep = 1
    }
    
    private func continueToActive() {
        guard let mode = selectedMode else { return }
        
        appState.activeMode = mode
        appState.currentStep = 3
        appState.statusText = "Initializing..."
        
        log.info("Mode selected: \(mode.rawValue)")
    }
}

#Preview {
    ModeSelectionView()
        .environmentObject(AppState())
}
