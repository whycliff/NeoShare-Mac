import Foundation
import AVFoundation
import Combine

/// Orchestrates signaling, capture, and WebRTC publishing for cast mode.
final class CastSessionManager: NSObject, ObservableObject {
    @Published var isRunning = false
    @Published var lastError: String?
    @Published var statusText = "Idle"

    private let signalingClient: SignalingClient
    private let webRtcService: WebRtcService
    private let screenCaptureService: ScreenCaptureService
    private let audioCaptureService: AudioCaptureService

    private var signalingTask: Task<Void, Never>?

    override init() {
        self.signalingClient = SignalingClient()
        self.webRtcService = WebRtcService()
        self.screenCaptureService = ScreenCaptureService()
        self.audioCaptureService = AudioCaptureService()
        super.init()

        screenCaptureService.frameDelegate = self
        audioCaptureService.audioDelegate = self
        bindSignalingEvents()
        bindPeerEvents()
    }

    func start(
        targetIp: String,
        pin: String?,
        audioSource: AudioSource
    ) async -> Bool {
        guard !isRunning else {
            return true
        }

        await MainActor.run {
            self.statusText = "Connecting..."
            self.lastError = nil
        }

        let port = ProcessInfo.processInfo.environment["NEOSHARE_PORT"] ?? "8080"
        let wsUrl = "ws://\(targetIp):\(port)/ws"

        await signalingClient.connect(to: wsUrl)

        if !signalingClient.isConnected {
            await publishError("Unable to connect to signaling server at \(wsUrl)")
            return false
        }

        let peerReady = await webRtcService.createPeerConnection()
        if !peerReady {
            await publishError(webRtcService.webrtcError ?? "Failed to create WebRTC connection")
            return false
        }

        if let pin {
            do {
                try await signalingClient.sendPin(pin)
            } catch {
                await publishError("PIN authentication failed: \(error.localizedDescription)")
                return false
            }
        }

        let captureReady = await screenCaptureService.startCapture()
        if !captureReady {
            await publishError(screenCaptureService.captureError ?? "Failed to start screen capture")
            return false
        }

        let shouldCaptureSystemAudio = audioSource == .systemAudio || audioSource == .both
        let shouldCaptureMicrophone = audioSource == .microphone || audioSource == .both

        if audioSource != .videoOnly {
            let audioReady = await audioCaptureService.startCapture(
                captureSystemAudio: shouldCaptureSystemAudio,
                captureMicrophone: shouldCaptureMicrophone
            )

            if !audioReady {
                await publishError(audioCaptureService.audioError ?? "Failed to start audio capture")
                return false
            }
        }

        guard let offerSdp = await webRtcService.createOffer() else {
            await publishError(webRtcService.webrtcError ?? "Could not create offer SDP")
            return false
        }

        let didSetOffer = await webRtcService.setLocalDescription(offerSdp, isOffer: true)
        if !didSetOffer {
            await publishError(webRtcService.webrtcError ?? "Could not set local offer SDP")
            return false
        }

        do {
            try await signalingClient.sendOffer(sdp: offerSdp)
        } catch {
            await publishError("Failed to send offer: \(error.localizedDescription)")
            return false
        }

        await MainActor.run {
            self.isRunning = true
            self.statusText = "Casting"
        }

        return true
    }

    func stop() {
        signalingTask?.cancel()
        screenCaptureService.stopCapture()
        audioCaptureService.stopCapture()
        webRtcService.closePeerConnection()
        signalingClient.disconnect()

        DispatchQueue.main.async {
            self.isRunning = false
            self.statusText = "Stopped"
        }
    }

    private func bindSignalingEvents() {
        signalingTask = Task { [weak self] in
            guard let self else { return }

            for await message in self.signalingClient.messageReceived.values {
                await self.handleSignalingMessage(message)
            }
        }
    }

    private func bindPeerEvents() {
        webRtcService.onIceCandidate = { [weak self] candidate in
            guard let self else { return }

            Task {
                do {
                    try await self.signalingClient.sendIceCandidate(candidate)
                } catch {
                    await self.publishError("Failed to send ICE candidate: \(error.localizedDescription)")
                }
            }
        }

        webRtcService.onConnectionStateChange = { [weak self] state in
            guard let self else { return }

            DispatchQueue.main.async {
                switch state {
                case .connected:
                    self.statusText = "Connected"
                case .connecting:
                    self.statusText = "Connecting..."
                case .failed:
                    self.statusText = "Connection failed"
                case .disconnected, .closed:
                    self.statusText = "Disconnected"
                case .new:
                    self.statusText = "Negotiating..."
                }
            }
        }
    }

    private func handleSignalingMessage(_ message: SignalingMessage) async {
        switch message.type {
        case "auth_success":
            await MainActor.run {
                self.statusText = "Authenticated - Ready to cast"
            }
        case "auth_failed":
            await publishError(message.message ?? "Authentication failed")
        case "answer":
            guard let sdp = message.sdp ?? message.data?.sdp else { return }
            _ = await webRtcService.setRemoteDescription(sdp, isOffer: false)
        case "offer":
            guard let sdp = message.sdp ?? message.data?.sdp else { return }
            _ = await webRtcService.setRemoteDescription(sdp, isOffer: true)

            if let answer = await webRtcService.createAnswer() {
                _ = await webRtcService.setLocalDescription(answer, isOffer: false)
                try? await signalingClient.sendAnswer(sdp: answer)
            }
        case "candidate", "ice_candidate":
            guard let candidate = message.candidate ?? message.data?.candidate else { return }
            _ = await webRtcService.addIceCandidate(candidate)
        case "error":
            await publishError(message.message ?? message.data?.error ?? "Received signaling error")
        default:
            break
        }
    }

    @MainActor
    private func publishError(_ message: String) {
        self.lastError = message
        self.statusText = "Error"
        self.isRunning = false
    }

    deinit {
        signalingTask?.cancel()
    }
}

extension CastSessionManager: FrameCaptureDelegate {
    func didCaptureFrame(_ pixelBuffer: CVPixelBuffer) {
        Task {
            _ = await webRtcService.addVideoTrack(from: pixelBuffer)
        }
    }
}

extension CastSessionManager: AudioSampleDelegate {
    func didCaptureAudioBuffer(_ buffer: [Float]) {
        Task {
            _ = await webRtcService.addAudioTrack(from: buffer)
        }
    }
}
