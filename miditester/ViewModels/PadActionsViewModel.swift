import Combine
import Foundation

final class PadActionsViewModel: ObservableObject {
    struct LogEntry: Identifiable {
        let id = UUID()
        let messageDescription: String
        let bytes: [UInt8]
        let timestamp: Date
    }

    @Published var preset: MIDIPreset {
        didSet {
            presetStore.currentPreset = preset
            if tempoValue < Double(preset.tempoSlider.minValue) || tempoValue > Double(preset.tempoSlider.maxValue) {
                tempoValue = Double(preset.tempoSlider.minValue)
            }
        }
    }

    @Published var tempoValue: Double {
        didSet {
            let clamped = min(max(tempoValue, Double(preset.tempoSlider.minValue)), Double(preset.tempoSlider.maxValue))
            if tempoValue != clamped {
                tempoValue = clamped
                return
            }
            defaults.set(Int(clamped), forKey: tempoDefaultsKey)
        }
    }

    @Published private(set) var logEntries: [LogEntry] = []

    private let midiOutputManager: MIDIOutputManager
    private weak var bluetoothService: BluetoothMIDIService?
    private let presetStore: PresetStore
    private let defaults = UserDefaults.standard
    private var cancellables = Set<AnyCancellable>()
    private let tempoDefaultsKey = "com.miditester.tempoValue"
    private let logLimit = 20

    init(outputManager: MIDIOutputManager,
         bluetoothService: BluetoothMIDIService,
         presetStore: PresetStore = PresetStore()) {
        midiOutputManager = outputManager
        self.bluetoothService = bluetoothService
        self.presetStore = presetStore
        let initialPreset = presetStore.currentPreset
        let storedTempo = defaults.integer(forKey: tempoDefaultsKey)
        let clampedTempo: Double
        if storedTempo >= Int(initialPreset.tempoSlider.minValue) && storedTempo <= Int(initialPreset.tempoSlider.maxValue) {
            clampedTempo = Double(storedTempo)
        } else {
            clampedTempo = Double(initialPreset.tempoSlider.minValue)
        }
        preset = initialPreset
        tempoValue = clampedTempo

        presetStore.$currentPreset
            .receive(on: DispatchQueue.main)
            .sink { [weak self] preset in
                self?.preset = preset
            }
            .store(in: &cancellables)
    }

    func trigger(action: PadAction) {
        midiOutputManager.send(message: action.message, defaultChannel: preset.defaultChannel)
        appendLog(for: action.message)
    }

    func sendTempoControl() {
        let value = UInt8(tempoValue.rounded())
        midiOutputManager.sendControlChange(controller: preset.tempoSlider.controller,
                                            value: value,
                                            channel: preset.defaultChannel)
        appendLog(description: "Tempo CC \(preset.tempoSlider.controller)", bytes: [value])
    }

    func resetToDefaultPreset() {
        preset = .blueboardInspired
    }

    func setDefaultChannel(_ channel: UInt8) {
        preset.defaultChannel = clampChannel(channel)
    }

    func setTempoController(_ controller: UInt8) {
        preset.tempoSlider.controller = min(controller, 127)
    }

    func setTempoRange(min minimum: UInt8, max maximum: UInt8) {
        let clampedMin = Swift.min(minimum, 127)
        let clampedMax = Swift.min(maximum, 127)
        preset.tempoSlider.minValue = Swift.min(clampedMin, clampedMax)
        preset.tempoSlider.maxValue = Swift.max(clampedMin, clampedMax)
        tempoValue = Swift.min(Swift.max(tempoValue, Double(preset.tempoSlider.minValue)),
                               Double(preset.tempoSlider.maxValue))
    }

    func updateControlChange(for action: PadAction, controller: UInt8? = nil, value: UInt8? = nil) {
        guard let index = preset.padActions.firstIndex(where: { $0.id == action.id }) else { return }
        var updatedAction = preset.padActions[index]
        switch updatedAction.message.type {
        case let .controlChange(existingController, existingValue):
            let newController = controller ?? existingController
            let newValue = value ?? existingValue
            updatedAction.message = MIDIMessage(id: updatedAction.message.id,
                                                name: updatedAction.message.name,
                                                channel: updatedAction.message.channel,
                                                type: .controlChange(controller: min(newController, 127),
                                                                     value: min(newValue, 127)),
                                                systemImageName: updatedAction.message.systemImageName)
            preset.padActions[index] = updatedAction
        default:
            break
        }
    }

    func startAdvertisingIfNeeded() {
        bluetoothService?.startAdvertising()
    }

    func stopAdvertising() {
        bluetoothService?.stopAdvertising()
    }

    func exportPresetData() throws -> Data {
        try presetStore.exportData()
    }

    func loadPreset(from data: Data) throws {
        try presetStore.loadFromData(data)
    }

    private func appendLog(for message: MIDIMessage) {
        let bytes = message.midiBytes(defaultChannel: preset.defaultChannel)
        appendLog(description: message.name, bytes: bytes)
    }

    private func appendLog(description: String, bytes: [UInt8]) {
        DispatchQueue.main.async {
            let entry = LogEntry(messageDescription: description,
                                 bytes: bytes,
                                 timestamp: Date())
            self.logEntries.insert(entry, at: 0)
            if self.logEntries.count > self.logLimit {
                self.logEntries.removeLast(self.logEntries.count - self.logLimit)
            }
        }
    }
}
