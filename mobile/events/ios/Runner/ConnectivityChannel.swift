import Foundation
import Flutter
import Network

/**
 * Native iOS Connectivity Channel using Apple's Network.framework (NWPathMonitor).
 * Monitors OS network path satisfaction without HTTP pinging or backend verification.
 */
class ConnectivityChannel: NSObject, FlutterStreamHandler {
    static let methodChannelName = "com.tenteam.events/connectivity_method"
    static let eventChannelName = "com.tenteam.events/connectivity"

    private var monitor: NWPathMonitor?
    private let queue = DispatchQueue(label: "com.tenteam.events.networkMonitor")
    private var eventSink: FlutterEventSink?

    func register(with messenger: FlutterBinaryMessenger) {
        let methodChannel = FlutterMethodChannel(name: ConnectivityChannel.methodChannelName, binaryMessenger: messenger)
        methodChannel.setMethodCallHandler { [weak self] (call, result) in
            if call.method == "getInitialConnectivity" {
                result(self?.getCurrentState() ?? [
                    "isConnected": false,
                    "isValidated": false,
                    "connectionType": "none"
                ])
            } else {
                result(FlutterMethodNotImplemented)
            }
        }

        let eventChannel = FlutterEventChannel(name: ConnectivityChannel.eventChannelName, binaryMessenger: messenger)
        eventChannel.setStreamHandler(self)
    }

    func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        self.eventSink = events
        startMonitoring()
        // Send initial state immediately
        events(getCurrentState())
        return nil
    }

    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        stopMonitoring()
        self.eventSink = nil
        return nil
    }

    private func startMonitoring() {
        guard monitor == nil else { return }

        let newMonitor = NWPathMonitor()
        newMonitor.pathUpdateHandler = { [weak self] path in
            guard let self = self else { return }
            let state = self.parsePath(path)
            DispatchQueue.main.async {
                self.eventSink?(state)
            }
        }
        newMonitor.start(queue: queue)
        self.monitor = newMonitor
    }

    private func stopMonitoring() {
        monitor?.cancel()
        monitor = nil
    }

    private func getCurrentState() -> [String: Any] {
        if let currentPath = monitor?.currentPath {
            return parsePath(currentPath)
        }
        // One-shot check if monitor hasn't started yet
        let tempMonitor = NWPathMonitor()
        tempMonitor.start(queue: queue)
        let state = parsePath(tempMonitor.currentPath)
        tempMonitor.cancel()
        return state
    }

    private func parsePath(_ path: NWPath) -> [String: Any] {
        let isSatisfied = path.status == .satisfied
        var connectionType = "none"

        if path.usesInterfaceType(.wifi) {
            connectionType = "wifi"
        } else if path.usesInterfaceType(.cellular) {
            connectionType = "mobile"
        } else if path.usesInterfaceType(.wiredEthernet) {
            connectionType = "ethernet"
        } else if isSatisfied {
            connectionType = "other"
        }

        return [
            "isConnected": isSatisfied,
            "isValidated": isSatisfied,
            "connectionType": isSatisfied ? connectionType : "none"
        ]
    }
}

