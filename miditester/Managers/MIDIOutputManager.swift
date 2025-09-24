import Combine
import CoreMIDI
import Foundation

struct MIDIDestination: Identifiable, Equatable {
    let endpoint: MIDIEndpointRef
    let name: String
    let uniqueID: Int32

    var id: Int32 { uniqueID }
}

final class MIDIOutputManager: ObservableObject {
    @Published private(set) var destinations: [MIDIDestination] = []
    @Published var selectedDestination: MIDIDestination? {
        didSet {
            if let uniqueID = selectedDestination?.uniqueID {
                defaults.set(uniqueID, forKey: selectedDestinationKey)
            }
        }
    }

    private let defaults = UserDefaults.standard
    private let selectedDestinationKey = "com.miditester.selectedDestination"

    private var client = MIDIClientRef()
    private var outputPort = MIDIPortRef()
    private let queue = DispatchQueue(label: "com.miditester.midiQueue")

    init() {
        bootstrapClient()
        refreshDestinations()
        restoreSelectionIfPossible()
    }

    deinit {
        MIDIPortDispose(outputPort)
        MIDIClientDispose(client)
    }

    func refreshDestinations() {
        let destinationCount = MIDIGetNumberOfDestinations()
        var nextDestinations: [MIDIDestination] = []
        for index in 0..<destinationCount {
            let endpoint = MIDIGetDestination(index)
            if endpoint != 0, let destination = makeDestination(from: endpoint) {
                nextDestinations.append(destination)
            }
        }
        DispatchQueue.main.async {
            self.destinations = nextDestinations
            if let selected = self.selectedDestination,
               !nextDestinations.contains(selected) {
                self.selectedDestination = nextDestinations.first
            } else if self.selectedDestination == nil {
                self.selectedDestination = nextDestinations.first
            }
            self.restoreSelectionIfPossible()
        }
    }

    func send(message: MIDIMessage, defaultChannel: UInt8) {
        guard let destination = selectedDestination else { return }
        let clampedChannel = clampChannel(defaultChannel)
        let bytes = message.midiBytes(defaultChannel: clampedChannel)
        send(rawBytes: bytes, to: destination)
    }

    func sendControlChange(controller: UInt8, value: UInt8, channel: UInt8) {
        guard let destination = selectedDestination else { return }
        let status: UInt8 = 0xB0 | clampChannel(channel)
        let bytes: [UInt8] = [status, controller, value]
        send(rawBytes: bytes, to: destination)
    }

    private func bootstrapClient() {
        MIDIClientCreateWithBlock("com.miditester.client" as CFString, &client) { [weak self] _ in
            self?.refreshDestinations()
        }

        MIDIOutputPortCreate(client, "com.miditester.output" as CFString, &outputPort)
    }

    private func send(rawBytes: [UInt8], to destination: MIDIDestination) {
        guard !rawBytes.isEmpty else { return }
        queue.async { [weak self] in
            guard let self else { return }
            var packetList = MIDIPacketList()
            let timestamp: MIDITimeStamp = 0
            rawBytes.withUnsafeBufferPointer { buffer in
                guard let baseAddress = buffer.baseAddress else { return }
                var packet = MIDIPacketListInit(&packetList)
                packet = MIDIPacketListAdd(&packetList,
                                            1024,
                                            packet,
                                            timestamp,
                                            buffer.count,
                                            baseAddress)
                guard packet != nil else { return }
                MIDISend(self.outputPort, destination.endpoint, &packetList)
            }
        }
    }

    private func makeDestination(from endpoint: MIDIEndpointRef) -> MIDIDestination? {
        var nameRef: Unmanaged<CFString>?
        let nameStatus = MIDIObjectGetStringProperty(endpoint, kMIDIPropertyDisplayName, &nameRef)
        var uniqueID: Int32 = 0
        let uniqueStatus = MIDIObjectGetIntegerProperty(endpoint, kMIDIPropertyUniqueID, &uniqueID)

        guard nameStatus == noErr, uniqueStatus == noErr,
              let cfName = nameRef?.takeRetainedValue() else {
            nameRef?.release()
            return nil
        }

        let name = cfName as String
        return MIDIDestination(endpoint: endpoint, name: name, uniqueID: uniqueID)
    }

    private func restoreSelectionIfPossible() {
        let storedID = Int32(truncatingIfNeeded: defaults.integer(forKey: selectedDestinationKey))
        guard storedID != 0,
              (selectedDestination == nil || selectedDestination?.uniqueID == storedID),
              let match = destinations.first(where: { $0.uniqueID == storedID }) else {
            return
        }
        selectedDestination = match
    }
}
