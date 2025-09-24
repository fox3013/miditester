import Combine
import Foundation
import SwiftUI
import UniformTypeIdentifiers

final class PresetStore: ObservableObject {
    @Published var currentPreset: MIDIPreset {
        didSet {
            persistPreset()
        }
    }

    private let defaults = UserDefaults.standard
    private let defaultsKey = "com.miditester.currentPreset"

    init() {
        if let data = defaults.data(forKey: defaultsKey),
           let preset = try? JSONDecoder().decode(MIDIPreset.self, from: data) {
            currentPreset = preset
        } else {
            currentPreset = .blueboardInspired
            persistPreset()
        }
    }

    func loadFromData(_ data: Data) throws {
        let preset = try JSONDecoder().decode(MIDIPreset.self, from: data)
        DispatchQueue.main.async {
            self.currentPreset = preset
        }
    }

    func exportData() throws -> Data {
        try JSONEncoder().encode(currentPreset)
    }

    private func persistPreset() {
        if let data = try? JSONEncoder().encode(currentPreset) {
            defaults.set(data, forKey: defaultsKey)
        }
    }
}

struct PresetFileDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    static var writableContentTypes: [UTType] { [.json] }

    var preset: MIDIPreset

    init(preset: MIDIPreset) {
        self.preset = preset
    }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        preset = try JSONDecoder().decode(MIDIPreset.self, from: data)
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        let data = try JSONEncoder().encode(preset)
        return FileWrapper(regularFileWithContents: data)
    }
}
