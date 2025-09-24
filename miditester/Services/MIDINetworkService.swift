import Combine
import CoreMIDI
import Foundation

final class MIDINetworkService: ObservableObject {
    struct Peer: Identifiable, Equatable {
        let name: String
        let host: String

        var id: String { "\(host)-\(name)" }
    }

    @Published private(set) var isSessionEnabled: Bool = false
    @Published private(set) var connectedPeers: [Peer] = []

    private let session = MIDINetworkSession.default()
    private weak var outputManager: MIDIOutputManager?
    private var observers: [NSObjectProtocol] = []

    init(outputManager: MIDIOutputManager) {
        self.outputManager = outputManager
        configureNotifications()
        refreshState()
    }

    deinit {
        observers.forEach(NotificationCenter.default.removeObserver)
    }

    func joinSession() {
        session.isEnabled = true
        session.connectionPolicy = .anyone
        refreshState()
        outputManager?.refreshDestinations()
    }

    func leaveSession() {
        session.isEnabled = false
        refreshState()
        outputManager?.refreshDestinations()
    }

    private func configureNotifications() {
        let center = NotificationCenter.default
        let sessionChange = center.addObserver(forName: .midiNetworkSessionDidChange,
                                               object: session,
                                               queue: .main) { [weak self] _ in
            self?.refreshState()
            self?.outputManager?.refreshDestinations()
        }
        observers.append(sessionChange)

        let connectionChange = center.addObserver(forName: .midiNetworkConnectionDidChange,
                                                  object: session,
                                                  queue: .main) { [weak self] _ in
            self?.refreshState()
            self?.outputManager?.refreshDestinations()
        }
        observers.append(connectionChange)
    }

    private func refreshState() {
        DispatchQueue.main.async {
            self.isSessionEnabled = self.session.isEnabled
            let connections = (self.session.connections as? Set<MIDINetworkConnection>) ?? []
            let peers = connections.map { connection -> Peer in
                let host = connection.host
                return Peer(name: host.name, host: "\(host.address):\(host.port)")
            }
            .sorted { $0.name < $1.name }
            self.connectedPeers = peers
        }
    }
}

private extension Notification.Name {
    static let midiNetworkSessionDidChange = Notification.Name("MIDINetworkSessionDidChangeNotification")
    static let midiNetworkConnectionDidChange = Notification.Name("MIDINetworkConnectionDidChangeNotification")
}
