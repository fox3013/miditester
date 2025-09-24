import Combine
import Foundation
#if canImport(CoreBluetooth)
import CoreBluetooth
#endif

final class BluetoothMIDIService: NSObject, ObservableObject {
    #if canImport(CoreBluetooth)
    @Published private(set) var isAdvertising = false
    @Published private(set) var bluetoothState: CBManagerState = .unknown

    private let midiServiceUUID = CBUUID(string: "03B80E5A-EDE8-4B33-A751-6CE34EC4C700")
    private let midiCharacteristicUUID = CBUUID(string: "7772E5DB-3868-4112-A1A9-F2669D106BF3")

    private var peripheralManager: CBPeripheralManager?
    private var midiCharacteristic: CBMutableCharacteristic?
    #else
    @Published private(set) var isAdvertising = false
    @Published private(set) var bluetoothStateDescription = "Unavailable"
    #endif

    override init() {
        super.init()
        #if canImport(CoreBluetooth)
        peripheralManager = CBPeripheralManager(delegate: self, queue: nil)
        #endif
    }

    func startAdvertising() {
        #if canImport(CoreBluetooth)
        guard let peripheralManager, bluetoothState == .poweredOn else { return }
        if midiCharacteristic == nil {
            configureService(on: peripheralManager)
        }
        peripheralManager.startAdvertising([CBAdvertisementDataServiceUUIDsKey: [midiServiceUUID]])
        isAdvertising = true
        #endif
    }

    func stopAdvertising() {
        #if canImport(CoreBluetooth)
        peripheralManager?.stopAdvertising()
        isAdvertising = false
        #endif
    }
}

#if canImport(CoreBluetooth)
extension BluetoothMIDIService: CBPeripheralManagerDelegate {
    func peripheralManagerDidUpdateState(_ peripheral: CBPeripheralManager) {
        bluetoothState = peripheral.state
        if peripheral.state != .poweredOn {
            isAdvertising = false
        }
    }

    func peripheralManager(_ peripheral: CBPeripheralManager, didReceiveWrite requests: [CBATTRequest]) {
        // Future enhancement: forward incoming data to MIDIOutputManager if acting as a bridge.
        requests.forEach { peripheral.respond(to: $0, withResult: .success) }
    }

    private func configureService(on peripheralManager: CBPeripheralManager) {
        let characteristic = CBMutableCharacteristic(type: midiCharacteristicUUID,
                                                     properties: [.writeWithoutResponse],
                                                     value: nil,
                                                     permissions: [.writeable])
        let service = CBMutableService(type: midiServiceUUID, primary: true)
        service.characteristics = [characteristic]
        peripheralManager.add(service)
        midiCharacteristic = characteristic
    }
}
#endif
