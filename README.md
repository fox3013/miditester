# Miditester

SwiftUI iOS/iPadOS app that emits CoreMIDI events over Network/BLE sessions to drive Pro Metronome or similar hosts.

## Features

- CoreMIDI client with dynamic destination discovery and selection.
- Bonjour RTP-MIDI session management with peer visibility.
- Pad grid delivering Play/Stop/Tempo +/-/Tap/Prev/Next commands plus a tempo slider.
- Preset system (Codable) with import/export and user customisation of CC mappings.
- Optional BLE MIDI peripheral advertising scaffold (CBPeripheralManager).
- Logging overlay for the most recent MIDI messages.

## Getting Started

1. Open `miditester.xcodeproj` with Xcode 15+. Target iOS/iPadOS 17 or later.
2. Ensure `CoreMIDI` (and optionally `CoreBluetooth`) capabilities are enabled in Signing & Capabilities.
3. Build & run on a physical device. Select the desired MIDI destination from the Pads tab.
4. Join the network session from Settings, then connect from the Pro Metronome host.
5. Trigger pads or adjust the tempo slider to confirm control messages are received.

## Testing Checklist

- [ ] Pads send the expected real-time/CC messages (verify with Pro Metronome or a MIDI monitor).
- [ ] Tempo slider updates the host tempo and logs packets in the overlay.
- [ ] Import/export preset JSON to confirm persistence works.
- [ ] Network session toggling refreshes destinations and shows connected peers.
- [ ] (Optional) BLE advertising appears on the host when enabled.
- [ ] App remains responsive after backgrounding/foregrounding.

## Preset JSON Format

Presets are saved as `MIDIPreset` JSON documents. Export a preset to inspect the schema before crafting custom mappings.

