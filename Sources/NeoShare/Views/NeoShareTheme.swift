import SwiftUI

enum NeoShareTheme {
    static let pageBg = Color.white
    static let cardBg = Color(red: 24.0 / 255.0, green: 8.0 / 255.0, blue: 49.0 / 255.0)
    static let textPrimary = Color.white
    static let textSecondary = Color(red: 204.0 / 255.0, green: 204.0 / 255.0, blue: 204.0 / 255.0)
    static let mutedText = Color(red: 153.0 / 255.0, green: 153.0 / 255.0, blue: 153.0 / 255.0)
    static let accentPrimary = Color(red: 0.0 / 255.0, green: 146.0 / 255.0, blue: 121.0 / 255.0)
    static let accentSecondary = Color(red: 107.0 / 255.0, green: 70.0 / 255.0, blue: 193.0 / 255.0)
    static let successTop = Color(red: 52.0 / 255.0, green: 199.0 / 255.0, blue: 89.0 / 255.0)
    static let successBottom = Color(red: 40.0 / 255.0, green: 167.0 / 255.0, blue: 69.0 / 255.0)
    static let dangerTop = Color(red: 1.0, green: 59.0 / 255.0, blue: 48.0 / 255.0)
    static let dangerBottom = Color(red: 204.0 / 255.0, green: 0.0, blue: 0.0)
    static let disconnectRed = Color(red: 220.0 / 255.0, green: 53.0 / 255.0, blue: 69.0 / 255.0)
    static let cardOverlay = Color.white.opacity(0.1)
    static let modeHover = Color(red: 0.0 / 255.0, green: 146.0 / 255.0, blue: 121.0 / 255.0).opacity(0.2)
}

struct NeoShareCard<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        content
            .padding(40)
            .frame(maxWidth: 1200)
            .background(NeoShareTheme.cardBg)
            .cornerRadius(16)
            .shadow(color: .black.opacity(0.3), radius: 32, x: 0, y: 8)
    }
}

struct NeoShareLogo: View {
    var size: CGFloat = 20

    var body: some View {
        HStack(spacing: 8) {
            Image("icon")
                .resizable()
                .interpolation(.high)
                .frame(width: size * 1.6, height: size * 1.6)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            Text("Neo")
                .foregroundColor(NeoShareTheme.accentPrimary)
                .font(.system(size: size, weight: .semibold))
            + Text("Share")
                .foregroundColor(NeoShareTheme.accentSecondary)
                .font(.system(size: size, weight: .semibold))
        }
    }
}

struct WiFiBadge: View {
    let ssid: String

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "wifi")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(NeoShareTheme.textPrimary)
            Text(ssid)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(NeoShareTheme.textPrimary)
        }
    }
}

struct NeoSharePrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundColor(.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(
                LinearGradient(
                    colors: [NeoShareTheme.successTop, NeoShareTheme.successBottom],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .cornerRadius(8)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .offset(y: configuration.isPressed ? 0 : -2)
    }
}

struct NeoShareDangerButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold))
            .foregroundColor(.white)
            .padding(.horizontal, 18)
            .padding(.vertical, 12)
            .background(
                LinearGradient(
                    colors: [NeoShareTheme.dangerTop, NeoShareTheme.dangerBottom],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .cornerRadius(8)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .offset(y: configuration.isPressed ? 0 : -2)
    }
}

struct NeoShareBackButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .medium))
            .foregroundColor(configuration.isPressed ? NeoShareTheme.accentPrimary : NeoShareTheme.textPrimary)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(configuration.isPressed ? Color.white.opacity(0.2) : NeoShareTheme.cardOverlay)
            .cornerRadius(8)
    }
}

struct HoverLiftModifier: ViewModifier {
    @State private var isHovering = false

    func body(content: Content) -> some View {
        content
            .scaleEffect(isHovering ? 1.01 : 1.0)
            .offset(y: isHovering ? -2 : 0)
            .animation(.easeOut(duration: 0.14), value: isHovering)
            .onHover { hovering in
                isHovering = hovering
            }
    }
}

extension View {
    func hoverLift() -> some View {
        modifier(HoverLiftModifier())
    }
}
