import Foundation

/// PIN resolver converts hexadecimal PIN to IP address
class PinResolver {
    
    /// Resolves a 6, 8, or 10 character hex PIN to an IP address.
    /// Algorithm parity with neoshare_multi_platform-main/js/pinUtils.js.
    static func resolve(pin: String, localIP: String? = nil) -> String? {
        let cleanPin = pin.uppercased()
        
        // Validate PIN format
        guard isValidPin(cleanPin) else {
            return nil
        }

        switch cleanPin.count {
        case 6:
            // 6-char mode: XXYYZZ where ZZ is salt and XX/YY are XORed octets c/d.
            guard
                let xorThird = Int(cleanPin.prefix(2), radix: 16),
                let xorFourth = Int(cleanPin.dropFirst(2).prefix(2), radix: 16),
                let salt = Int(cleanPin.suffix(2), radix: 16)
            else { return nil }

            let c = xorThird ^ salt
            let d = xorFourth ^ salt

            guard (0...255).contains(c), (0...255).contains(d) else {
                return nil
            }

            guard
                let prefix = extractPrefix(from: localIP),
                prefix.count == 2,
                let a = prefix.first,
                let b = prefix.last
            else {
                return nil
            }

            return "\(a).\(b).\(c).\(d)"
        case 8:
            // 8-char mode: direct IPv4 hex encoding.
            return convertHexToIp(cleanPin, octets: 4)
        case 10:
            // 10-char mode: first 8 chars XOR'd with final 2-char salt.
            guard
                let packed = UInt32(cleanPin.prefix(8), radix: 16),
                let salt = UInt8(cleanPin.suffix(2), radix: 16)
            else { return nil }

            let a = Int(UInt8((packed >> 24) & 0xFF) ^ salt)
            let b = Int(UInt8((packed >> 16) & 0xFF) ^ salt)
            let c = Int(UInt8((packed >> 8) & 0xFF) ^ salt)
            let d = Int(UInt8(packed & 0xFF) ^ salt)

            return "\(a).\(b).\(c).\(d)"
        default:
            return nil
        }
    }
    
    /// Validates PIN format (hex characters, correct length)
    private static func isValidPin(_ pin: String) -> Bool {
        let hexPattern = "^[0-9A-F]+$"
        guard let regex = try? NSRegularExpression(pattern: hexPattern) else {
            return false
        }
        
        let range = NSRange(pin.startIndex..<pin.endIndex, in: pin)
        return regex.firstMatch(in: pin, range: range) != nil &&
               [6, 8, 10].contains(pin.count)
    }
    
    /// Converts hex PIN to IP address
    private static func convertHexToIp(_ hex: String, octets: Int) -> String? {
        var ipOctets: [Int] = []
        
        for i in 0..<octets {
            let start = hex.index(hex.startIndex, offsetBy: i * 2)
            let end = hex.index(start, offsetBy: 2)
            let hexPair = String(hex[start..<end])
            
            guard let octet = Int(hexPair, radix: 16) else {
                return nil
            }
            
            // Ensure octet is in valid range (0-255)
            guard octet >= 0 && octet <= 255 else {
                return nil
            }
            
            ipOctets.append(octet)
        }
        
        return ipOctets.map(String.init).joined(separator: ".")
    }

    private static func extractPrefix(from localIP: String?) -> [Int]? {
        guard let localIP else { return nil }
        let octets = localIP.split(separator: ".").compactMap { Int($0) }
        guard octets.count >= 2 else { return nil }
        return Array(octets.prefix(2))
    }
    
    /// Generates a PIN from an IP address (reverse operation)
    static func generatePin(from ip: String) -> String? {
        let octets = ip.split(separator: ".").compactMap { Int($0) }
        
        guard octets.count >= 3 else { return nil }
        
        var pinHex = ""
        for octet in octets {
            guard octet >= 0 && octet <= 255 else { return nil }
            pinHex += String(format: "%02X", octet)
        }
        
        return pinHex
    }
}
