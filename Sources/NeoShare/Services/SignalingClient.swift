import Foundation
import Combine

/// WebSocket signaling client for peer connection negotiation
class SignalingClient: NSObject, ObservableObject {
    @Published var isConnected = false
    @Published var connectionError: String?
    
    private var webSocket: URLSessionWebSocketTask?
    private var session: URLSession?
    private var receiveTask: Task<Void, Error>?
    
    // MARK: - Connection Management
    
    /// Connect to signaling server
    /// - Parameter serverUrl: WebSocket server URL (e.g., "ws://192.168.1.100:8080")
    func connect(to serverUrl: String) async {
        guard let url = normalizedWebSocketURL(from: serverUrl) else {
            await updateError("Invalid server URL")
            return
        }
        
        let session = URLSession(configuration: .default)
        self.session = session
        
        let webSocket = session.webSocketTask(with: url)
        self.webSocket = webSocket
        webSocket.resume()
        
        await MainActor.run {
            self.isConnected = true
            self.connectionError = nil
        }
        
        // Start receiving messages
        await receiveMessages()
    }

    private func normalizedWebSocketURL(from rawUrl: String) -> URL? {
        guard var components = URLComponents(string: rawUrl) else {
            return nil
        }

        if components.scheme == nil {
            components.scheme = "ws"
        }

        if components.path.isEmpty || components.path == "/" {
            components.path = "/ws"
        }

        return components.url
    }
    
    /// Disconnect from signaling server
    func disconnect() {
        receiveTask?.cancel()
        webSocket?.cancel(with: .goingAway, reason: nil)
        webSocket = nil
        session = nil
        
        DispatchQueue.main.async {
            self.isConnected = false
        }
    }
    
    // MARK: - Message Sending
    
    /// Send signaling message to peer
    /// - Parameter message: SignalingMessage to send
    func send(_ message: SignalingMessage) async throws {
        guard let webSocket = webSocket else {
            throw SignalingError.notConnected
        }
        
        let encoder = JSONEncoder()
        let data = try encoder.encode(message)
        let string = String(data: data, encoding: .utf8) ?? ""
        
        try await webSocket.send(.string(string))
    }
    
    /// Send PIN authentication
    func sendPin(_ pin: String) async throws {
        let message = SignalingMessage.pinAuth(pin)
        try await send(message)
    }
    
    /// Send WebRTC offer
    func sendOffer(sdp: String) async throws {
        let message = SignalingMessage.offerMessage(sdp: sdp)
        try await send(message)
    }
    
    /// Send WebRTC answer
    func sendAnswer(sdp: String) async throws {
        let message = SignalingMessage.answerMessage(sdp: sdp)
        try await send(message)
    }
    
    /// Send ICE candidate
    func sendIceCandidate(_ candidate: IceCandidate) async throws {
        let message = SignalingMessage.iceCandidateMessage(candidate)
        try await send(message)
    }
    
    // MARK: - Message Receiving
    
    /// Receive messages from signaling server
    private func receiveMessages() async {
        receiveTask = Task {
            while !Task.isCancelled {
                do {
                    guard let webSocket = webSocket else {
                        throw SignalingError.notConnected
                    }
                    
                    let message = try await webSocket.receive()
                    
                    switch message {
                    case .string(let text):
                        await handleReceivedMessage(text)
                    case .data(let data):
                        if let text = String(data: data, encoding: .utf8) {
                            await handleReceivedMessage(text)
                        }
                    @unknown default:
                        break
                    }
                } catch {
                    if !Task.isCancelled {
                        await updateError("WebSocket error: \(error.localizedDescription)")
                    }
                    break
                }
            }
        }
    }
    
    /// Handle received signaling message
    private func handleReceivedMessage(_ text: String) async {
        guard let data = text.data(using: .utf8) else { return }
        
        let decoder = JSONDecoder()
        guard let message = try? decoder.decode(SignalingMessage.self, from: data) else {
            return
        }
        
        // Notify observers of message received
        await notifyMessageReceived(message)
    }
    
    // MARK: - Notifications
    
    var messageReceived = PassthroughSubject<SignalingMessage, Never>()
    
    private func notifyMessageReceived(_ message: SignalingMessage) async {
        DispatchQueue.main.async {
            self.messageReceived.send(message)
        }
    }
    
    // MARK: - Updates
    
    private func updateError(_ error: String) async {
        await MainActor.run {
            self.connectionError = error
            self.isConnected = false
        }
    }
}

// MARK: - Signaling Errors

enum SignalingError: Error, LocalizedError {
    case notConnected
    case invalidMessage
    case encodingError
    case decodingError(String)
    
    var errorDescription: String? {
        switch self {
        case .notConnected:
            return "Not connected to signaling server"
        case .invalidMessage:
            return "Invalid signaling message"
        case .encodingError:
            return "Failed to encode message"
        case .decodingError(let reason):
            return "Failed to decode message: \(reason)"
        }
    }
}
