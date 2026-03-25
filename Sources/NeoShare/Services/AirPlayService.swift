import Foundation
import AppKit

struct AirPlayDevice: Identifiable, Equatable {
    let id: String
    let name: String
    let serviceType: String
    let host: String?
    let port: Int?
}

/// AirPlay discovery and session state service.
final class AirPlayService: NSObject, ObservableObject {
    @Published var devices: [AirPlayDevice] = []
    @Published var isDiscovering = false
    @Published var isConnected = false
    @Published var selectedDevice: AirPlayDevice?
    @Published var statusText = "Idle"

    private var browsers: [NetServiceBrowser] = []
    private var discoveredServices: [String: NetService] = [:]
    private let preferredNames = ["NeoShare Receiver", "NeoShare"]

    func startDiscovery() {
        stopDiscovery()

        let serviceTypes = ["_airplay._tcp.", "_raop._tcp."]

        for serviceType in serviceTypes {
            let browser = NetServiceBrowser()
            browser.delegate = self
            browsers.append(browser)
            browser.searchForServices(ofType: serviceType, inDomain: "local.")
        }

        DispatchQueue.main.async {
            self.isDiscovering = true
            self.statusText = "Discovering AirPlay devices..."
        }
    }

    func stopDiscovery() {
        browsers.forEach { $0.stop() }
        browsers.removeAll()

        DispatchQueue.main.async {
            self.isDiscovering = false
            if !self.isConnected {
                self.statusText = "Discovery stopped"
            }
        }
    }

    func connect(to device: AirPlayDevice) {
        DispatchQueue.main.async {
            self.selectedDevice = device
            self.isConnected = true
            self.statusText = "Connected to \(device.name). Open system Screen Mirroring or Sound Output to start AirPlay."
        }
    }

    func disconnect() {
        DispatchQueue.main.async {
            self.selectedDevice = nil
            self.isConnected = false
            self.statusText = "Disconnected"
        }
    }

    func connectToPreferredReceiverIfAvailable() -> Bool {
        guard let preferred = devices.first(where: { device in
            preferredNames.contains { token in
                device.name.localizedCaseInsensitiveContains(token)
            }
        }) else {
            return false
        }

        connect(to: preferred)
        return true
    }

    @discardableResult
    func openScreenMirroringSettings() -> Bool {
        if let url = URL(string: "x-apple.systempreferences:com.apple.Displays-Settings.extension") {
            return NSWorkspace.shared.open(url)
        }
        return false
    }

    @discardableResult
    func openSoundOutputSettings() -> Bool {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.sound") {
            return NSWorkspace.shared.open(url)
        }
        return false
    }

    private func upsertDevice(from service: NetService) {
        let id = "\(service.type)|\(service.name)|\(service.domain)"
        let device = AirPlayDevice(
            id: id,
            name: service.name,
            serviceType: service.type,
            host: service.hostName,
            port: service.port > 0 ? service.port : nil
        )

        DispatchQueue.main.async {
            if let idx = self.devices.firstIndex(where: { $0.id == id }) {
                self.devices[idx] = device
            } else {
                self.devices.append(device)
                self.devices.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
            }

            if self.devices.isEmpty {
                self.statusText = "No devices found"
            } else if !self.isConnected {
                self.statusText = "Found \(self.devices.count) AirPlay device(s)"
                _ = self.connectToPreferredReceiverIfAvailable()
            }
        }
    }
}

extension AirPlayService: NetServiceBrowserDelegate {
    func netServiceBrowserWillSearch(_ browser: NetServiceBrowser) {}

    func netServiceBrowser(_ browser: NetServiceBrowser, didNotSearch errorDict: [String: NSNumber]) {
        DispatchQueue.main.async {
            self.statusText = "Discovery failed"
            self.isDiscovering = false
        }
    }

    func netServiceBrowserDidStopSearch(_ browser: NetServiceBrowser) {
        DispatchQueue.main.async {
            self.isDiscovering = false
        }
    }

    func netServiceBrowser(_ browser: NetServiceBrowser, didFind service: NetService, moreComing: Bool) {
        let key = "\(service.type)|\(service.name)|\(service.domain)"
        discoveredServices[key] = service
        service.delegate = self
        service.resolve(withTimeout: 2.5)

        if !moreComing {
            DispatchQueue.main.async {
                self.isDiscovering = false
            }
        }
    }

    func netServiceBrowser(_ browser: NetServiceBrowser, didRemove service: NetService, moreComing: Bool) {
        let key = "\(service.type)|\(service.name)|\(service.domain)"
        discoveredServices.removeValue(forKey: key)

        DispatchQueue.main.async {
            self.devices.removeAll { $0.id == key }

            if !moreComing {
                self.statusText = self.devices.isEmpty ? "No devices found" : "Found \(self.devices.count) AirPlay device(s)"
            }
        }
    }
}

extension AirPlayService: NetServiceDelegate {
    func netServiceDidResolveAddress(_ sender: NetService) {
        upsertDevice(from: sender)
    }

    func netService(_ sender: NetService, didNotResolve errorDict: [String: NSNumber]) {
        upsertDevice(from: sender)
    }
}
