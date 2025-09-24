import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @EnvironmentObject private var viewModel: PadActionsViewModel
    @EnvironmentObject private var networkService: MIDINetworkService
    @EnvironmentObject private var bluetoothService: BluetoothMIDIService

    @State private var showExporter = false
    @State private var showImporter = false
    @State private var exportedDocument = PresetFileDocument(preset: .blueboardInspired)
    @State private var importError: String?

    var body: some View {
        NavigationStack {
            Form {
                presetSection
                padActionsSection
                networkSection
                bluetoothSection
                presetIOSection
            }
            .navigationTitle("Settings")
            .alert("Import Failed", isPresented: Binding(
                get: { importError != nil },
                set: { if !$0 { importError = nil } }
            )) {
                Button("OK", role: .cancel) {
                    importError = nil
                }
            } message: {
                if let importError {
                    Text(importError)
                }
            }
            .fileExporter(isPresented: $showExporter,
                           document: exportedDocument,
                           contentType: .json,
                           defaultFilename: "miditester-preset") { _ in }
            .fileImporter(isPresented: $showImporter,
                          allowedContentTypes: [.json],
                          allowsMultipleSelection: false) { result in
                switch result {
                case let .success(urls):
                    guard let url = urls.first else { return }
                    do {
                        let data = try Data(contentsOf: url)
                        try viewModel.loadPreset(from: data)
                    } catch {
                        importError = error.localizedDescription
                    }
                case let .failure(error):
                    importError = error.localizedDescription
                }
            }
        }
    }

    private var presetSection: some View {
        Section("Preset") {
            Stepper(value: Binding(
                get: { Int(viewModel.preset.defaultChannel) },
                set: { viewModel.setDefaultChannel(UInt8($0)) }
            ), in: 0...15) {
                Text("MIDI Channel: \(viewModel.preset.defaultChannel + 1)")
            }

            Stepper(value: Binding(
                get: { Int(viewModel.preset.tempoSlider.controller) },
                set: { viewModel.setTempoController(UInt8($0)) }
            ), in: 0...127) {
                Text("Tempo Controller CC: \(viewModel.preset.tempoSlider.controller)")
            }

            HStack {
                Text("Tempo Range")
                Spacer()
                Text("\(viewModel.preset.tempoSlider.minValue) – \(viewModel.preset.tempoSlider.maxValue)")
            }
            HStack {
                Stepper("Min", value: Binding(
                    get: { Int(viewModel.preset.tempoSlider.minValue) },
                    set: { newValue in
                        viewModel.setTempoRange(min: UInt8(newValue), max: viewModel.preset.tempoSlider.maxValue)
                    }
                ), in: 0...127)
                Stepper("Max", value: Binding(
                    get: { Int(viewModel.preset.tempoSlider.maxValue) },
                    set: { newValue in
                        viewModel.setTempoRange(min: viewModel.preset.tempoSlider.minValue, max: UInt8(newValue))
                    }
                ), in: 0...127)
            }
        }
    }

    private var padActionsSection: some View {
        Section("Pad Actions") {
            ForEach(viewModel.preset.padActions) { action in
                switch action.message.type {
                case let .controlChange(controller, value):
                    VStack(alignment: .leading, spacing: 8) {
                        Text(action.message.name)
                            .font(.headline)
                        Stepper(value: Binding(
                            get: { Int(controller) },
                            set: { viewModel.updateControlChange(for: action, controller: UInt8($0)) }
                        ), in: 0...127) {
                            Text("Controller: CC\(controller)")
                        }
                        Stepper(value: Binding(
                            get: { Int(value) },
                            set: { viewModel.updateControlChange(for: action, value: UInt8($0)) }
                        ), in: 0...127) {
                            Text("Value: \(value)")
                        }
                    }
                default:
                    HStack {
                        Text(action.message.name)
                        Spacer()
                        Text("Fixed")
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private var networkSection: some View {
        Section("Network MIDI") {
            Toggle(isOn: Binding(
                get: { networkService.isSessionEnabled },
                set: { isOn in
                    if isOn {
                        networkService.joinSession()
                    } else {
                        networkService.leaveSession()
                    }
                }
            )) {
                Text("Enable Bonjour Session")
            }

            if networkService.connectedPeers.isEmpty {
                Text("No peers connected")
                    .foregroundStyle(.secondary)
            } else {
                ForEach(networkService.connectedPeers) { peer in
                    VStack(alignment: .leading) {
                        Text(peer.name)
                        Text(peer.host)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private var bluetoothSection: some View {
        #if canImport(CoreBluetooth)
        return Section("Bluetooth MIDI") {
            Toggle(isOn: Binding(
                get: { bluetoothService.isAdvertising },
                set: { isOn in
                    if isOn {
                        viewModel.startAdvertisingIfNeeded()
                    } else {
                        viewModel.stopAdvertising()
                    }
                }
            )) {
                Text("Advertise BLE MIDI Peripheral")
            }
        }
        #else
        return Section("Bluetooth MIDI") {
            Text("Bluetooth MIDI not available on this device")
        }
        #endif
    }

    private var presetIOSection: some View {
        Section("Preset I/O") {
            Button("Export Preset") {
                exportedDocument = PresetFileDocument(preset: viewModel.preset)
                showExporter = true
            }
            Button("Import Preset") {
                showImporter = true
            }
        }
    }
}
