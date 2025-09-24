import SwiftUI

@main
struct MiditesterApp: App {
    @StateObject private var midiOutputManager: MIDIOutputManager
    @StateObject private var networkService: MIDINetworkService
    @StateObject private var bluetoothService: BluetoothMIDIService
    @StateObject private var padActionsViewModel: PadActionsViewModel

    init() {
        let midiOutputManager = MIDIOutputManager()
        let networkService = MIDINetworkService(outputManager: midiOutputManager)
        let bluetoothService = BluetoothMIDIService()
        let padActionsViewModel = PadActionsViewModel(outputManager: midiOutputManager,
                                                      bluetoothService: bluetoothService)
        _midiOutputManager = StateObject(wrappedValue: midiOutputManager)
        _networkService = StateObject(wrappedValue: networkService)
        _bluetoothService = StateObject(wrappedValue: bluetoothService)
        _padActionsViewModel = StateObject(wrappedValue: padActionsViewModel)
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(midiOutputManager)
                .environmentObject(networkService)
                .environmentObject(bluetoothService)
                .environmentObject(padActionsViewModel)
        }
    }
}
