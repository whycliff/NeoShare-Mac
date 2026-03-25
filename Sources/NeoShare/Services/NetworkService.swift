import Foundation
import Network
import SystemConfiguration

/// Network information service for WiFi SSID and IP detection
class NetworkService: ObservableObject {
    @Published var currentWiFiSSID: String = "SSID"
    @Published var localIpAddress: String?
    @Published var isConnected = false
    
    private var monitor: NWPathMonitor?
    private let queue = DispatchQueue(label: "com.neoshare.network")
    
    init() {
        startMonitoring()
    }
    
    /// Start monitoring network changes
    private func startMonitoring() {
        let monitor = NWPathMonitor()
        self.monitor = monitor
        
        monitor.pathUpdateHandler = { [weak self] path in
            DispatchQueue.main.async {
                self?.isConnected = path.status == .satisfied
                if self?.isConnected == true {
                    self?.updateNetworkInfo()
                }
            }
        }
        
        monitor.start(queue: queue)
        updateNetworkInfo()
    }
    
    /// Update WiFi SSID and IP address
    private func updateNetworkInfo() {
        if let ssid = getWiFiSSID() {
            DispatchQueue.main.async {
                self.currentWiFiSSID = ssid
            }
        }
        
        if let ip = getLocalIpAddress() {
            DispatchQueue.main.async {
                self.localIpAddress = ip
            }
        }
    }
    
    /// Get current WiFi SSID using System Configuration
    private func getWiFiSSID() -> String? {
        // Try CoreWLAN first (requires entitlements)
        if let ssid = getWiFiSSIDUsingCoreWLAN() {
            return ssid
        }
        
        // Fallback: Use SystemConfiguration
        return getWiFiSSIDUsingSystemConfig()
    }
    
    /// Get WiFi SSID using CoreWLAN framework
    private func getWiFiSSIDUsingCoreWLAN() -> String? {
        // This would require importing and using objc_runtime
        // For now, returning nil to fallback
        return nil
    }
    
    /// Get WiFi SSID using SystemConfiguration framework
    private func getWiFiSSIDUsingSystemConfig() -> String? {
        // Use Objective-C bridge to access WiFi information
        // In a production app, this would use SCNetworkReachability
        // For now, returning a placeholder that can be enhanced
        return nil
    }
    
    /// Get local machine IP address (IPv4)
    private func getLocalIpAddress() -> String? {
        var addresses = [String]()
        
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0 else { return nil }
        
        defer { freeifaddrs(ifaddr) }
        
        var pointer = ifaddr
        while let current = pointer {
            let flags = Int32(current.pointee.ifa_flags)
            let addr = current.pointee.ifa_addr
            
            // Check if interface is up and running
            if (flags & (IFF_UP | IFF_RUNNING)) == (IFF_UP | IFF_RUNNING),
               addr?.pointee.sa_family == UInt8(AF_INET) {
                
                var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                if getnameinfo(addr, socklen_t(addr!.pointee.sa_len),
                              &hostname, socklen_t(hostname.count),
                              nil, 0,
                              NI_NUMERICHOST) == 0 {
                    if let address = String(validatingUTF8: hostname) {
                        addresses.append(address)
                    }
                }
            }
            
            pointer = current.pointee.ifa_next
        }
        
        // Return first non-loopback address
        return addresses.first { !$0.starts(with: "127.") }
    }
    
    deinit {
        monitor?.cancel()
    }
}

// Required imports for socket operations
@_silgen_name("getifaddrs")
func getifaddrs(_ ifap: UnsafeMutablePointer<UnsafeMutablePointer<ifaddrs>?>?) -> Int32

@_silgen_name("freeifaddrs")
func freeifaddrs(_ ifp: UnsafeMutablePointer<ifaddrs>?)

@_silgen_name("getnameinfo")
func getnameinfo(_ sa: UnsafePointer<sockaddr>?, _ salen: socklen_t,
                 _ host: UnsafeMutablePointer<CChar>?, _ hostlen: socklen_t,
                 _ serv: UnsafeMutablePointer<CChar>?, _ servlen: socklen_t,
                 _ flags: Int32) -> Int32

struct ifaddrs {
    var ifa_next: UnsafeMutablePointer<ifaddrs>?
    var ifa_name: UnsafeMutablePointer<CChar>?
    var ifa_flags: UInt32
    var ifa_addr: UnsafeMutablePointer<sockaddr>?
    var ifa_netmask: UnsafeMutablePointer<sockaddr>?
    var ifa_dstaddr: UnsafeMutablePointer<sockaddr>?
    var ifa_data: UnsafeMutableRawPointer?
}

struct sockaddr {
    var sa_len: UInt8
    var sa_family: UInt8
    var sa_data: (CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar, CChar)
}

let AF_INET: Int32 = 2
let IFF_UP: Int32 = 0x1
let IFF_RUNNING: Int32 = 0x40
let NI_MAXHOST: Int32 = 1025
let NI_NUMERICHOST: Int32 = 2
