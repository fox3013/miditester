import SwiftUI

struct PadActionsView: View {
    @EnvironmentObject private var viewModel: PadActionsViewModel
    @EnvironmentObject private var midiOutputManager: MIDIOutputManager
    @EnvironmentObject private var networkService: MIDINetworkService

    private let columns = [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())]

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                destinationPicker

                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(viewModel.preset.padActions) { action in
                        Button {
                            viewModel.trigger(action: action)
                        } label: {
                            VStack(spacing: 8) {
                                Image(systemName: action.message.systemImageName)
                                    .font(.system(size: 28))
                                Text(action.message.name)
                                    .font(.headline)
                                    .multilineTextAlignment(.center)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(PadButtonStyle(colorName: action.colorName))
                        .accessibilityIdentifier("padAction_\(action.message.name)")
                    }
                }

                tempoSlider

                Spacer()
            }
            .padding()
            .navigationTitle(viewModel.preset.name)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: viewModel.resetToDefaultPreset) {
                        Image(systemName: "arrow.counterclockwise")
                    }
                    .accessibilityLabel("Reset to default preset")
                }
            }
        }
    }

    private var destinationPicker: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Output Destination")
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack {
                Menu {
                    ForEach(midiOutputManager.destinations) { destination in
                        Button(destination.name) {
                            midiOutputManager.selectedDestination = destination
                        }
                    }
                } label: {
                    Label(midiOutputManager.selectedDestination?.name ?? "None",
                          systemImage: "dot.radiowaves.left.and.right")
                        .labelStyle(.titleAndIcon)
                        .padding(8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color(.secondarySystemBackground)))
                }

                if networkService.isSessionEnabled {
                    Image(systemName: "wifi")
                        .foregroundStyle(.green)
                        .accessibilityLabel("Network session active")
                }
            }

            if midiOutputManager.selectedDestination == nil {
                Text("Select a MIDI destination to begin sending messages.")
                    .font(.footnote)
                    .foregroundStyle(.red)
            }

            if !networkService.connectedPeers.isEmpty {
                HStack(spacing: 4) {
                    Image(systemName: "person.2.fill")
                    Text(networkService.connectedPeers.map { $0.name }.joined(separator: ", "))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var tempoSlider: some View {
        VStack(alignment: .leading) {
            HStack {
                Text(viewModel.preset.tempoSlider.label)
                    .font(.headline)
                Spacer()
                Text("\(Int(viewModel.tempoValue))")
                    .font(.body)
                    .monospacedDigit()
                    .accessibilityLabel("Tempo value \(Int(viewModel.tempoValue))")
            }
            Slider(value: Binding(
                get: { viewModel.tempoValue },
                set: { newValue in
                    viewModel.tempoValue = newValue
                    viewModel.sendTempoControl()
                }
            ),
                   in: Double(viewModel.preset.tempoSlider.minValue)...Double(viewModel.preset.tempoSlider.maxValue),
                   step: 1)
        }
    }
}

private struct PadButtonStyle: ButtonStyle {
    let colorName: String

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(16)
            .frame(minHeight: 88)
            .background(backgroundColor.opacity(configuration.isPressed ? 0.6 : 0.85))
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .foregroundColor(.white)
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.7), value: configuration.isPressed)
    }

    private var backgroundColor: Color {
        switch colorName.lowercased() {
        case "red":
            return .red
        case "green":
            return .green
        case "orange":
            return .orange
        case "teal":
            return .teal
        case "blue":
            return .blue
        default:
            return .accentColor
        }
    }
}
