import Foundation
import AVFoundation

/// Audio capture service for system audio, microphone, and mixing
class AudioCaptureService: NSObject, ObservableObject {
    @Published var isCapturing = false
    @Published var audioError: String?
    @Published var microphoneVolume: Float = 1.0
    @Published var systemAudioVolume: Float = 0.8
    @Published var hasSystemAudio = false
    @Published var hasMicrophone = false
    
    private var audioEngine: AVAudioEngine?
    private var systemAudioTap: AUAudioUnit?
    private var microphoneInput: AVAudioInputNode?
    
    var audioDelegate: AudioSampleDelegate?
    
    // MARK: - Initialization
    
    override init() {
        super.init()
        setupAudioSession()
        checkAudioDevices()
    }
    
    // MARK: - Setup
    
    private func setupAudioSession() {
        // AVAudioSession is iOS-only. On macOS we prepare AVAudioEngine lazily
        // when capture starts and rely on system-level audio device permissions.
    }
    
    private func checkAudioDevices() {
        // Check for system audio
        hasSystemAudio = checkSystemAudioDevice()
        
        // Check microphone availability using AVAudioEngine input format.
        let engine = AVAudioEngine()
        let inputFormat = engine.inputNode.inputFormat(forBus: 0)
        hasMicrophone = inputFormat.channelCount > 0
    }
    
    private func checkSystemAudioDevice() -> Bool {
        // Check if BlackHole or other loopback device is installed
        // This requires checking audio devices via AudioToolbox or CoreAudio
        // For now, we'll assume system audio capture needs BlackHole installed
        return false // User must install BlackHole separately
    }
    
    // MARK: - Capture Control
    
    /// Start capturing audio
    func startCapture(
        captureSystemAudio: Bool,
        captureMicrophone: Bool
    ) async -> Bool {
        guard !isCapturing else { return true }
        
        do {
            let engine = AVAudioEngine()
            self.audioEngine = engine
            
            if captureMicrophone {
                try setupMicrophoneInput(engine: engine)
            }
            
            if captureSystemAudio {
                try setupSystemAudioCapture(engine: engine)
            }
            
            let audioFormat = engine.inputNode.outputFormat(forBus: 0)
            
            // Attach tap to input node for recording
            engine.inputNode.installTap(
                onBus: 0,
                bufferSize: 4096,
                format: audioFormat
            ) { [weak self] buffer, time in
                self?.handleAudioBuffer(buffer)
            }
            
            try engine.start()
            
            await MainActor.run {
                self.isCapturing = true
                self.audioError = nil
            }
            
            return true
        } catch {
            await updateError("Audio capture failed: \(error.localizedDescription)")
            return false
        }
    }
    
    /// Stop capturing audio
    func stopCapture() {
        guard isCapturing, let engine = audioEngine else { return }
        
        engine.stop()
        engine.inputNode.removeTap(onBus: 0)
        
        DispatchQueue.main.async {
            self.isCapturing = false
        }
    }
    
    // MARK: - Microphone Setup
    
    private func setupMicrophoneInput(engine: AVAudioEngine) throws {
        let input = engine.inputNode

        // Voice processing may not be available on all macOS devices.
        if input.isVoiceProcessingBypassed {
            try? input.setVoiceProcessingEnabled(true)
        }
    }
    
    // MARK: - System Audio Setup
    
    private func setupSystemAudioCapture(engine: AVAudioEngine) throws {
        // Note: System audio capture on macOS requires either:
        // 1. BlackHole virtual audio device (recommended)
        // 2. Custom CoreAudio HAL plugin
        // 3. Using third-party solution
        
        // This is a placeholder showing the intended architecture
        // User must install BlackHole for system audio capture
        
        // Example with BlackHole (if installed):
        // Select BlackHole device from available audio devices
        // and route engine input to capture from it
        
        Logger.log("System audio capture requires BlackHole audio device to be installed")
    }
    
    // MARK: - Audio Buffer Handling
    
    private func handleAudioBuffer(_ buffer: AVAudioPCMBuffer) {
        // Get audio data from buffer
        guard let channelData = buffer.floatChannelData else { return }
        
        let frames = buffer.frameLength
        let channels = Int(buffer.format.channelCount)
        
        // Mix volumes
        let mixedBuffer = mixAudioBuffers(
            channelData: channelData,
            frames: frames,
            channels: channels
        )
        
        // Send to delegate for encoding
        audioDelegate?.didCaptureAudioBuffer(mixedBuffer)
    }
    
    private func mixAudioBuffers(
        channelData: UnsafePointer<UnsafeMutablePointer<Float>>,
        frames: AVAudioFrameCount,
        channels: Int
    ) -> [Float] {
        var mixed = [Float](repeating: 0, count: Int(frames))
        
        for ch in 0..<channels {
            let data = channelData[ch]
            let volume = (ch == 0) ? systemAudioVolume : microphoneVolume
            
            for i in 0..<Int(frames) {
                mixed[i] += data[i] * volume
            }
        }
        
        return mixed
    }
    
    // MARK: - Configuration
    
    func setMicrophoneVolume(_ volume: Float) {
        microphoneVolume = max(0, min(volume, 1.0))
    }
    
    func setSystemAudioVolume(_ volume: Float) {
        systemAudioVolume = max(0, min(volume, 1.0))
    }
    
    // MARK: - Helpers
    
    private func updateError(_ message: String) async {
        await MainActor.run {
            self.audioError = message
        }
    }
}

// MARK: - Audio Sample Delegate

protocol AudioSampleDelegate: AnyObject {
    func didCaptureAudioBuffer(_ buffer: [Float])
}

// MARK: - Logger Helper

enum Logger {
    static func log(_ message: String) {
        #if DEBUG
        print("🎤 AudioCapture: \(message)")
        #endif
    }
}
