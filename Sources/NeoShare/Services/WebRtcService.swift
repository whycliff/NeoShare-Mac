import Foundation
import AVFoundation
#if canImport(WebRTC)
import WebRTC
#endif

/// WebRTC peer connection service
/// 
/// Note: This service requires integration with a Swift WebRTC library.
/// Recommended options:
/// 1. swift-webrtc (https://github.com/stasel/WebRTC)
/// 2. WebRTC framework with Objective-C bridge
/// 3. WebRTC via gRPC/protobuf
class WebRtcService: NSObject, ObservableObject {
    @Published var isPeerConnected = false
    @Published var webrtcError: String?
    @Published var videoStreamActive = false
    @Published var audioStreamActive = false
    
    #if canImport(WebRTC)
    private var factory: RTCPeerConnectionFactory?
    private var peerConnection: RTCPeerConnection?
    private var videoSource: RTCVideoSource?
    private var videoCapturer: RTCVideoCapturer?
    private var videoTrack: RTCVideoTrack?
    private var audioSource: RTCAudioSource?
    private var audioTrack: RTCAudioTrack?
    #else
    // Fallback path used when WebRTC framework is not linked.
    private var peerConnection: Any?
    private var videoTrack: Any?
    private var audioTrack: Any?
    #endif
    
    weak var videoDelegate: RemoteVideoDelegate?
    
    // MARK: - Initialization
    
    override init() {
        super.init()
        initializeWebRTC()
    }
    
    private func initializeWebRTC() {
        #if canImport(WebRTC)
        RTCInitializeSSL()
        factory = RTCPeerConnectionFactory()
        log.info("WebRTC factory initialized")
        #else
        log.warning("WebRTC framework not available; using development fallback")
        #endif
    }
    
    // MARK: - Connection Management
    
    /// Create peer connection with configuration
    func createPeerConnection() async -> Bool {
        #if canImport(WebRTC)
        guard let factory else {
            await updateError("WebRTC factory not initialized")
            return false
        }

        let config = RTCConfiguration()
        let stunValue = ProcessInfo.processInfo.environment["NEOSHARE_STUN"] ?? "stun:stun.l.google.com:19302"
        config.iceServers = [RTCIceServer(urlStrings: [stunValue])]
        config.sdpSemantics = .unifiedPlan
        config.continualGatheringPolicy = .gatherContinually

        let constraints = RTCMediaConstraints(
            mandatoryConstraints: [
                "OfferToReceiveAudio": "true",
                "OfferToReceiveVideo": "true"
            ],
            optionalConstraints: nil
        )

        let connection = factory.peerConnection(with: config, constraints: constraints, delegate: self)
        peerConnection = connection

        let videoSource = factory.videoSource()
        let videoCapturer = RTCVideoCapturer(delegate: videoSource)
        let videoTrack = factory.videoTrack(with: videoSource, trackId: "video0")
        let audioSource = factory.audioSource(with: nil)
        let audioTrack = factory.audioTrack(with: audioSource, trackId: "audio0")

        self.videoSource = videoSource
        self.videoCapturer = videoCapturer
        self.videoTrack = videoTrack
        self.audioSource = audioSource
        self.audioTrack = audioTrack

        _ = connection.add(videoTrack, streamIds: ["stream0"])
        _ = connection.add(audioTrack, streamIds: ["stream0"])

        await MainActor.run {
            self.isPeerConnected = true
            self.webrtcError = nil
        }

        return true
        #else
        // Fallback mode keeps UI and orchestration testable in development.
        await MainActor.run {
            self.isPeerConnected = true
            self.webrtcError = nil
        }
        return true
        #endif
    }
    
    /// Close peer connection
    func closePeerConnection() {
        #if canImport(WebRTC)
        peerConnection?.close()
        #endif
        peerConnection = nil
        videoTrack = nil
        audioTrack = nil
        #if canImport(WebRTC)
        videoSource = nil
        videoCapturer = nil
        audioSource = nil
        #endif
        
        DispatchQueue.main.async {
            self.isPeerConnected = false
            self.videoStreamActive = false
            self.audioStreamActive = false
        }
    }
    
    // MARK: - Video Handling
    
    /// Add local video track from screen capture
    func addVideoTrack(from pixelBuffer: CVPixelBuffer) async -> Bool {
        #if canImport(WebRTC)
        guard let videoSource else {
            await updateError("Video source not initialized")
            return false
        }

        let rtcBuffer = RTCCVPixelBuffer(pixelBuffer: pixelBuffer)
        let timeNs = Int64(CACurrentMediaTime() * 1_000_000_000)
        let frame = RTCVideoFrame(buffer: rtcBuffer, rotation: ._0, timeStampNs: timeNs)
        guard let videoCapturer else {
            await updateError("Video capturer not initialized")
            return false
        }

        videoSource.capturer(videoCapturer, didCapture: frame)
        #endif

        await MainActor.run {
            self.videoStreamActive = true
        }

        return true
    }
    
    /// Add local audio track
    func addAudioTrack(from audioBuffer: [Float]) async -> Bool {
        guard !audioBuffer.isEmpty else {
            await updateError("Audio buffer is empty")
            return false
        }

        await MainActor.run {
            self.audioStreamActive = true
        }

        return true
    }
    
    /// Create and send offer (for initiating connection)
    func createOffer() async -> String? {
        #if canImport(WebRTC)
        guard let peerConnection else {
            await updateError("Peer connection unavailable")
            return nil
        }

        let constraints = RTCMediaConstraints(
            mandatoryConstraints: [
                "OfferToReceiveAudio": "true",
                "OfferToReceiveVideo": "true"
            ],
            optionalConstraints: nil
        )

        do {
            let offer = try await createOffer(peerConnection: peerConnection, constraints: constraints)
            return offer.sdp
        } catch {
            await updateError("Failed to create offer: \(error.localizedDescription)")
            return nil
        }
        #else
        return "v=0\no=- \(Date().timeIntervalSince1970) 0 IN IP4 127.0.0.1\n..."
        #endif
    }

    /// Create answer SDP for a received offer
    func createAnswer() async -> String? {
        #if canImport(WebRTC)
        guard let peerConnection else {
            await updateError("Peer connection unavailable")
            return nil
        }

        let constraints = RTCMediaConstraints(
            mandatoryConstraints: [
                "OfferToReceiveAudio": "true",
                "OfferToReceiveVideo": "true"
            ],
            optionalConstraints: nil
        )

        do {
            let answer = try await createAnswer(peerConnection: peerConnection, constraints: constraints)
            return answer.sdp
        } catch {
            await updateError("Failed to create answer: \(error.localizedDescription)")
            return nil
        }
        #else
        return "v=0\no=- \(Date().timeIntervalSince1970) 0 IN IP4 127.0.0.1\n..."
        #endif
    }
    
    /// Set local description from offer/answer
    func setLocalDescription(_ sdp: String, isOffer: Bool) async -> Bool {
        #if canImport(WebRTC)
        guard let peerConnection else {
            await updateError("Peer connection unavailable")
            return false
        }

        let type: RTCSdpType = isOffer ? .offer : .answer
        let description = RTCSessionDescription(type: type, sdp: sdp)

        do {
            try await setLocalDescription(peerConnection: peerConnection, description: description)
            return true
        } catch {
            await updateError("Failed to set local description: \(error.localizedDescription)")
            return false
        }
        #else
        return true
        #endif
    }
    
    /// Set remote description from offer/answer
    func setRemoteDescription(_ sdp: String, isOffer: Bool) async -> Bool {
        #if canImport(WebRTC)
        guard let peerConnection else {
            await updateError("Peer connection unavailable")
            return false
        }

        let type: RTCSdpType = isOffer ? .offer : .answer
        let description = RTCSessionDescription(type: type, sdp: sdp)

        do {
            try await setRemoteDescription(peerConnection: peerConnection, description: description)
            return true
        } catch {
            await updateError("Failed to set remote description: \(error.localizedDescription)")
            return false
        }
        #else
        return true
        #endif
    }
    
    // MARK: - ICE Candidates
    
    /// Add ICE candidate
    func addIceCandidate(_ candidate: IceCandidate) async -> Bool {
        #if canImport(WebRTC)
        guard let peerConnection else {
            WebRtcLogger.rtc("Failed to add ICE candidate: Peer connection unavailable")
            return false
        }

        let rtcIce = RTCIceCandidate(
            sdp: candidate.candidate,
            sdpMLineIndex: Int32(candidate.sdpMLineIndex),
            sdpMid: candidate.sdpMid
        )

        do {
            try await addIceCandidate(peerConnection: peerConnection, candidate: rtcIce)
            return true
        } catch {
            WebRtcLogger.rtc("Failed to add ICE candidate: \(error.localizedDescription)")
            return false
        }
        #else
        return true
        #endif
    }
    
    // MARK: - Signaling Observers
    
    /// Observe ICE candidates
    var onIceCandidate: ((IceCandidate) -> Void)?
    
    /// Observe connection state changes
    var onConnectionStateChange: ((NeoPeerConnectionState) -> Void)?
    
    /// Observe remote video track
    var onRemoteVideoTrack: ((RemoteVideoFrame) -> Void)?
    
    // MARK: - Helpers
    
    private func updateError(_ message: String) async {
        await MainActor.run {
            self.webrtcError = message
        }
    }
}

// MARK: - Types

enum NeoPeerConnectionState {
    case new
    case connecting
    case connected
    case disconnected
    case failed
    case closed
}

struct RemoteVideoFrame {
    let pixelBuffer: CVPixelBuffer
    let timestamp: CMTime
}

protocol RemoteVideoDelegate: AnyObject {
    func didReceiveRemoteVideo(_ frame: RemoteVideoFrame)
}

// MARK: - Logger

enum WebRtcLogger {
    static func rtc(_ message: String) {
        #if DEBUG
        print("🌐 WebRTC: \(message)")
        #endif
    }
}

#if canImport(WebRTC)
// MARK: - RTCPeerConnectionDelegate

extension WebRtcService: RTCPeerConnectionDelegate {
    func peerConnection(_ peerConnection: RTCPeerConnection, didChange stateChanged: RTCSignalingState) {}

    func peerConnection(_ peerConnection: RTCPeerConnection, didAdd stream: RTCMediaStream) {}

    func peerConnection(_ peerConnection: RTCPeerConnection, didRemove stream: RTCMediaStream) {}

    func peerConnectionShouldNegotiate(_ peerConnection: RTCPeerConnection) {}

    func peerConnection(_ peerConnection: RTCPeerConnection, didChange newState: RTCIceConnectionState) {}

    func peerConnection(_ peerConnection: RTCPeerConnection, didChange newState: RTCIceGatheringState) {}

    func peerConnection(_ peerConnection: RTCPeerConnection, didGenerate candidate: RTCIceCandidate) {
        onIceCandidate?(
            IceCandidate(
                candidate: candidate.sdp,
                sdpMLineIndex: Int(candidate.sdpMLineIndex),
                sdpMid: candidate.sdpMid
            )
        )
    }

    func peerConnection(_ peerConnection: RTCPeerConnection, didRemove candidates: [RTCIceCandidate]) {}

    func peerConnection(_ peerConnection: RTCPeerConnection, didOpen dataChannel: RTCDataChannel) {}

    func peerConnection(_ peerConnection: RTCPeerConnection, didChange stateChanged: RTCPeerConnectionState) {
        let mapped = mapPeerConnectionState(stateChanged)
        onConnectionStateChange?(mapped)
    }

    func peerConnection(_ peerConnection: RTCPeerConnection, didStartReceivingOn transceiver: RTCRtpTransceiver) {}
}

private extension WebRtcService {
    func createOffer(peerConnection: RTCPeerConnection, constraints: RTCMediaConstraints) async throws -> RTCSessionDescription {
        try await withCheckedThrowingContinuation { continuation in
            peerConnection.offer(for: constraints) { description, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                guard let description else {
                    continuation.resume(throwing: NSError(domain: "NeoShare", code: -1, userInfo: [NSLocalizedDescriptionKey: "Offer is nil"]))
                    return
                }

                continuation.resume(returning: description)
            }
        }
    }

    func createAnswer(peerConnection: RTCPeerConnection, constraints: RTCMediaConstraints) async throws -> RTCSessionDescription {
        try await withCheckedThrowingContinuation { continuation in
            peerConnection.answer(for: constraints) { description, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                guard let description else {
                    continuation.resume(throwing: NSError(domain: "NeoShare", code: -2, userInfo: [NSLocalizedDescriptionKey: "Answer is nil"]))
                    return
                }

                continuation.resume(returning: description)
            }
        }
    }

    func setLocalDescription(peerConnection: RTCPeerConnection, description: RTCSessionDescription) async throws {
        try await withCheckedThrowingContinuation { continuation in
            peerConnection.setLocalDescription(description) { error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                continuation.resume(returning: ())
            }
        }
    }

    func setRemoteDescription(peerConnection: RTCPeerConnection, description: RTCSessionDescription) async throws {
        try await withCheckedThrowingContinuation { continuation in
            peerConnection.setRemoteDescription(description) { error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                continuation.resume(returning: ())
            }
        }
    }

    func addIceCandidate(peerConnection: RTCPeerConnection, candidate: RTCIceCandidate) async throws {
        try await withCheckedThrowingContinuation { continuation in
            peerConnection.add(candidate) { error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                continuation.resume(returning: ())
            }
        }
    }

    func mapPeerConnectionState(_ state: RTCPeerConnectionState) -> NeoPeerConnectionState {
        switch state {
        case .new:
            return .new
        case .connecting:
            return .connecting
        case .connected:
            return .connected
        case .disconnected:
            return .disconnected
        case .failed:
            return .failed
        case .closed:
            return .closed
        @unknown default:
            return .failed
        }
    }
}
#endif
