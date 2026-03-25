import Foundation

/// WebSocket signaling message types
struct SignalingMessage: Codable {
    let type: String
    let data: MessageData?
    let pin: String?
    let sdp: String?
    let candidate: IceCandidate?
    let message: String?
    
    enum CodingKeys: String, CodingKey {
        case type = "type"
        case data = "data"
        case pin = "pin"
        case sdp = "sdp"
        case candidate = "candidate"
        case message = "message"
    }

    init(
        type: String,
        data: MessageData? = nil,
        pin: String? = nil,
        sdp: String? = nil,
        candidate: IceCandidate? = nil,
        message: String? = nil
    ) {
        self.type = type
        self.data = data
        self.pin = pin
        self.sdp = sdp
        self.candidate = candidate
        self.message = message
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let decodedType = try container.decode(String.self, forKey: .type)
        let decodedData = try container.decodeIfPresent(MessageData.self, forKey: .data)
        let decodedPin = try container.decodeIfPresent(String.self, forKey: .pin)
        let decodedSdp = try container.decodeIfPresent(String.self, forKey: .sdp)
        let decodedCandidate = try container.decodeIfPresent(IceCandidate.self, forKey: .candidate)
        let decodedMessage = try container.decodeIfPresent(String.self, forKey: .message)

        let bridgedData: MessageData?
        if let decodedData {
            bridgedData = decodedData
        } else if decodedPin != nil || decodedSdp != nil || decodedCandidate != nil || decodedMessage != nil {
            bridgedData = MessageData(
                pin: decodedPin,
                candidate: decodedCandidate,
                sdp: decodedSdp,
                error: decodedMessage
            )
        } else {
            bridgedData = nil
        }

        self.type = decodedType
        self.data = bridgedData
        self.pin = decodedPin ?? bridgedData?.pin
        self.sdp = decodedSdp ?? bridgedData?.sdp
        self.candidate = decodedCandidate ?? bridgedData?.candidate
        self.message = decodedMessage ?? bridgedData?.error
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(type, forKey: .type)

        if let outgoingPin = pin ?? data?.pin {
            try container.encode(outgoingPin, forKey: .pin)
        }
        if let outgoingSdp = sdp ?? data?.sdp {
            try container.encode(outgoingSdp, forKey: .sdp)
        }
        if let outgoingCandidate = candidate ?? data?.candidate {
            try container.encode(outgoingCandidate, forKey: .candidate)
        }
        if let outgoingMessage = message ?? data?.error {
            try container.encode(outgoingMessage, forKey: .message)
        }
    }
}

/// Message data payload
struct MessageData: Codable {
    let pin: String?
    let offer: String?
    let answer: String?
    let candidate: IceCandidate?
    let remoteIp: String?
    let sdp: String?
    let error: String?
    
    enum CodingKeys: String, CodingKey {
        case pin = "pin"
        case offer = "offer"
        case answer = "answer"
        case candidate = "candidate"
        case remoteIp = "remote_ip"
        case sdp = "sdp"
        case error = "error"
    }
    
    init(pin: String? = nil,
         offer: String? = nil,
         answer: String? = nil,
         candidate: IceCandidate? = nil,
         remoteIp: String? = nil,
         sdp: String? = nil,
         error: String? = nil) {
        self.pin = pin
        self.offer = offer
        self.answer = answer
        self.candidate = candidate
        self.remoteIp = remoteIp
        self.sdp = sdp
        self.error = error
    }
}

/// ICE candidate for WebRTC
struct IceCandidate: Codable {
    let candidate: String
    let sdpMLineIndex: Int
    let sdpMid: String?
    
    enum CodingKeys: String, CodingKey {
        case candidate = "candidate"
        case sdpMLineIndex = "sdpMLineIndex"
        case sdpMid = "sdpMid"
    }
    
    init(candidate: String, sdpMLineIndex: Int, sdpMid: String? = nil) {
        self.candidate = candidate
        self.sdpMLineIndex = sdpMLineIndex
        self.sdpMid = sdpMid
    }
}

// MARK: - Message factory methods

extension SignalingMessage {
    static func auth(_ pin: String) -> SignalingMessage {
        SignalingMessage(
            type: "auth",
            pin: pin
        )
    }

    static func pinAuth(_ pin: String) -> SignalingMessage {
        auth(pin)
    }
    
    static func offerMessage(sdp: String) -> SignalingMessage {
        SignalingMessage(
            type: "offer",
            sdp: sdp
        )
    }
    
    static func answerMessage(sdp: String) -> SignalingMessage {
        SignalingMessage(
            type: "answer",
            sdp: sdp
        )
    }
    
    static func iceCandidateMessage(_ candidate: IceCandidate) -> SignalingMessage {
        SignalingMessage(
            type: "candidate",
            candidate: candidate
        )
    }
    
    static func errorMessage(_ error: String) -> SignalingMessage {
        SignalingMessage(
            type: "error",
            message: error
        )
    }
}
