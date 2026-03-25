import Foundation
import AVFoundation

/// Screen capture service for macOS using AVFoundation
class ScreenCaptureService: NSObject, ObservableObject {
    @Published var isCapturing = false
    @Published var captureError: String?
    @Published var frameRate = 30.0
    @Published var resolution = CGSize(width: 1920, height: 1080)
    
    private var displayStream: AVCaptureScreenInput?
    private var captureSession: AVCaptureSession?
    private var videoOutput: AVCaptureVideoDataOutput?
    private let captureQueue = DispatchQueue(label: "com.neoshare.screen-capture")
    
    var frameDelegate: FrameCaptureDelegate?
    
    // MARK: - Initialization
    
    override init() {
        super.init()
        requestScreenRecordingPermission()
    }
    
    // MARK: - Permission Handling
    
    /// Request screen recording permission from user
    private func requestScreenRecordingPermission() {
        // macOS will show permission dialog when first attempting to capture
        // This is handled automatically by the system
    }
    
    // MARK: - Capture Control
    
    /// Start capturing screen
    func startCapture() async -> Bool {
        guard !isCapturing else { return true }
        
        let session = AVCaptureSession()
        
        do {
            // Create screen capture input
            let input = AVCaptureScreenInput(displayID: CGMainDisplayID())
            input?.minFrameDuration = CMTime(value: 1, timescale: CMTimeScale(Int32(frameRate)))
            
            guard session.canAddInput(input!) else {
                await updateError("Cannot add screen input to session")
                return false
            }
            
            session.addInput(input!)
            self.displayStream = input
            
            // Create video output
            let output = AVCaptureVideoDataOutput()
            output.videoSettings = [
                kCVPixelBufferPixelFormatTypeKey as String: NSNumber(value: kCVPixelFormatType_32BGRA)
            ]
            output.setSampleBufferDelegate(self, queue: captureQueue)
            
            guard session.canAddOutput(output) else {
                await updateError("Cannot add video output to session")
                return false
            }
            
            session.addOutput(output)
            self.videoOutput = output
            
            // Start session
            session.startRunning()
            self.captureSession = session
            
            await MainActor.run {
                self.isCapturing = true
                self.captureError = nil
            }
            
            return true
        } catch {
            await updateError("Screen capture error: \(error.localizedDescription)")
            return false
        }
    }
    
    /// Stop capturing screen
    func stopCapture() {
        guard isCapturing, let session = captureSession else { return }
        
        captureQueue.async {
            session.stopRunning()
        }
        
        DispatchQueue.main.async {
            self.isCapturing = false
        }
    }
    
    // MARK: - Configuration
    
    /// Set capture frame rate
    func setFrameRate(_ fps: Double) async {
        frameRate = fps
        
        guard let input = displayStream else { return }
        
        let timescale = CMTimeScale(1000)
        let duration = CMTime(value: CMTimeValue(1000 / (fps * 1000.0)), timescale: timescale)
        input.minFrameDuration = duration
    }
    
    /// Set capture resolution
    func setResolution(_ width: Int, height: Int) {
        resolution = CGSize(width: width, height: height)
        // Resolution adjustment is handled in encoding service
    }
    
    // MARK: - Helpers
    
    private func updateError(_ message: String) async {
        await MainActor.run {
            self.captureError = message
        }
    }
}

// MARK: - AVCaptureVideoDataOutputSampleBufferDelegate

extension ScreenCaptureService: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else {
            return
        }
        
        // Notify delegate of new frame
        frameDelegate?.didCaptureFrame(pixelBuffer)
    }
}

// MARK: - Frame Capture Delegate

protocol FrameCaptureDelegate: AnyObject {
    func didCaptureFrame(_ pixelBuffer: CVPixelBuffer)
}
