import Foundation

struct PadAction: Identifiable, Codable, Equatable {
    let id: UUID
    var message: MIDIMessage
    var colorName: String

    init(id: UUID = UUID(), message: MIDIMessage, colorName: String = "blue") {
        self.id = id
        self.message = message
        self.colorName = colorName
    }
}

struct TempoSliderConfig: Codable, Equatable {
    var controller: UInt8
    var minValue: UInt8
    var maxValue: UInt8
    var label: String

    init(controller: UInt8, minValue: UInt8, maxValue: UInt8, label: String = "Tempo") {
        self.controller = controller
        self.minValue = minValue
        self.maxValue = maxValue
        self.label = label
    }
}

struct MIDIPreset: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var defaultChannel: UInt8
    var padActions: [PadAction]
    var tempoSlider: TempoSliderConfig

    init(id: UUID = UUID(), name: String, defaultChannel: UInt8, padActions: [PadAction], tempoSlider: TempoSliderConfig) {
        self.id = id
        self.name = name
        self.defaultChannel = defaultChannel
        self.padActions = padActions
        self.tempoSlider = tempoSlider
    }
}

extension MIDIPreset {
    static let blueboardInspired = MIDIPreset(
        name: "BlueBoard Inspired",
        defaultChannel: 0,
        padActions: [
            PadAction(message: MIDIMessage(name: "Play", type: .realTime(.start), systemImageName: "play.fill"), colorName: "green"),
            PadAction(message: MIDIMessage(name: "Stop", type: .realTime(.stop), systemImageName: "stop.fill"), colorName: "red"),
            PadAction(message: MIDIMessage(name: "Tempo +", type: .controlChange(controller: 20, value: 127), systemImageName: "plus"), colorName: "blue"),
            PadAction(message: MIDIMessage(name: "Tempo -", type: .controlChange(controller: 20, value: 1), systemImageName: "minus"), colorName: "blue"),
            PadAction(message: MIDIMessage(name: "Tap", type: .controlChange(controller: 21, value: 127), systemImageName: "hand.tap.fill"), colorName: "orange"),
            PadAction(message: MIDIMessage(name: "Prev", type: .controlChange(controller: 22, value: 0), systemImageName: "backward.fill"), colorName: "teal"),
            PadAction(message: MIDIMessage(name: "Next", type: .controlChange(controller: 22, value: 127), systemImageName: "forward.fill"), colorName: "teal"),
        ],
        tempoSlider: TempoSliderConfig(controller: 23, minValue: 0, maxValue: 127, label: "Tempo")
    )
}
