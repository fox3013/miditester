import Foundation

/// Describes supported MIDI messages that can be triggered from the UI.
struct MIDIMessage: Identifiable, Codable, Equatable {
    enum MessageType: Codable, Equatable {
        case noteOn(note: UInt8, velocity: UInt8)
        case noteOff(note: UInt8, velocity: UInt8)
        case controlChange(controller: UInt8, value: UInt8)
        case programChange(program: UInt8)
        case realTime(MIDIRealTimeMessage)
    }

    let id: UUID
    var name: String
    var channel: UInt8?
    var type: MessageType
    var systemImageName: String

    init(id: UUID = UUID(),
         name: String,
         channel: UInt8? = nil,
         type: MessageType,
         systemImageName: String) {
        self.id = id
        self.name = name
        self.channel = channel
        self.type = type
        self.systemImageName = systemImageName
    }

    func resolvedChannel(defaultChannel: UInt8) -> UInt8 {
        clampChannel(channel ?? defaultChannel)
    }

    func midiBytes(defaultChannel: UInt8) -> [UInt8] {
        switch type {
        case let .noteOn(note, velocity):
            return [0x90 | resolvedChannel(defaultChannel: defaultChannel), note, velocity]
        case let .noteOff(note, velocity):
            return [0x80 | resolvedChannel(defaultChannel: defaultChannel), note, velocity]
        case let .controlChange(controller, value):
            return [0xB0 | resolvedChannel(defaultChannel: defaultChannel), controller, value]
        case let .programChange(program):
            return [0xC0 | resolvedChannel(defaultChannel: defaultChannel), program]
        case let .realTime(message):
            return [message.statusByte]
        }
    }
}

enum MIDIRealTimeMessage: UInt8, Codable, CaseIterable {
    case start = 0xFA
    case stop = 0xFC
    case `continue` = 0xFB
    case clock = 0xF8
    case systemReset = 0xFF

    var statusByte: UInt8 { rawValue }
}

func clampChannel(_ channel: UInt8) -> UInt8 {
    min(channel, 0x0F)
}
