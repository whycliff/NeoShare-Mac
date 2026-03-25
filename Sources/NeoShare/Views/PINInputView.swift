import SwiftUI

struct PINInputView: View {
    @EnvironmentObject var appState: AppState
    @FocusState private var focusedIndex: Int?
    @State private var pinChars: [String] = Array(repeating: "", count: 6)
    @State private var ipAddress: String?
    @State private var showError = false
    @State private var errorMessage = ""
    
    private var pinInput: String { pinChars.joined() }
    
    var body: some View {
        NeoShareCard {
            VStack(spacing: 0) {
                header

                Text("Input connection code")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(NeoShareTheme.textPrimary)
                    .padding(.bottom, 30)

                HStack(spacing: 12) {
                    ForEach(0..<6, id: \.self) { idx in
                        pinCell(index: idx)
                    }
                }
                .padding(.bottom, 16)

                if let ip = ipAddress {
                    Text(ip)
                        .font(.system(size: 13, weight: .medium, design: .monospaced))
                        .foregroundColor(NeoShareTheme.textSecondary)
                        .padding(.bottom, 6)
                }

                if showError {
                    Text(errorMessage)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.red)
                        .padding(.bottom, 6)
                }

                VStack(spacing: 12) {
                    Image(systemName: "display")
                        .font(.system(size: 52, weight: .light))
                        .foregroundColor(NeoShareTheme.mutedText)
                        .opacity(0.8)

                    Text(appState.statusText)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(statusColor)
                }
                .padding(.top, 20)
                .padding(.bottom, 4)
            }
        }
        .onAppear {
            focusedIndex = 0
        }
        .onChange(of: pinInput) { value in
            if value.count == 6 {
                resolvePin(value)
                continueToMode()
            } else {
                ipAddress = nil
            }
        }
    }

    private var header: some View {
        HStack {
            NeoShareLogo(size: 20)
            Spacer()
            WiFiBadge(ssid: appState.wifiSSID)
        }
        .padding(.bottom, 40)
    }

    private func pinCell(index: Int) -> some View {
        TextField("", text: Binding(
            get: { pinChars[index] },
            set: { newValue in
                let filtered = newValue.uppercased().filter { "0123456789ABCDEF".contains($0) }
                let char = String(filtered.prefix(1))
                pinChars[index] = char
                if !char.isEmpty && index < 5 {
                    focusedIndex = index + 1
                }
            }
        ))
        .focused($focusedIndex, equals: index)
        .textFieldStyle(.plain)
        .multilineTextAlignment(.center)
        .font(.system(size: 24, weight: .semibold, design: .monospaced))
        .foregroundColor(NeoShareTheme.textPrimary)
        .frame(width: 50, height: 60)
        .background(Color.clear)
        .overlay(alignment: .bottom) {
            Rectangle()
                .fill(focusedIndex == index ? NeoShareTheme.accentPrimary : NeoShareTheme.textPrimary)
                .frame(height: 2)
        }
    }

    private var statusColor: Color {
        switch appState.statusType {
        case .disconnected:
            return NeoShareTheme.mutedText
        case .connecting:
            return NeoShareTheme.accentPrimary
        case .authenticated:
            return NeoShareTheme.accentPrimary
        case .warning:
            return .orange
        }
    }
    
    private func resolvePin(_ pin: String) {
        if let ip = PinResolver.resolve(pin: pin, localIP: appState.localIpAddress) {
            ipAddress = ip
            showError = false
        } else {
            showError = true
            errorMessage = "Invalid PIN format"
            ipAddress = nil
        }
    }
    
    private func continueToMode() {
        guard pinInput.count == 6 else { return }
        
        appState.currentPin = pinInput
        appState.deviceIpAddress = ipAddress
        appState.statusText = "Connecting..."
        appState.statusType = .connecting
        appState.currentStep = 2
        
        log.info("PIN entered: \(pinInput), Resolved IP: \(ipAddress ?? "N/A")")
    }
}

#Preview {
    PINInputView()
        .environmentObject(AppState())
}
