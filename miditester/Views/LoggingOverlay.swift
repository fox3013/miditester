import SwiftUI

struct LoggingOverlay: View {
    let entries: [PadActionsViewModel.LogEntry]

    var body: some View {
        if entries.isEmpty {
            EmptyView()
        } else {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Label("Recent MIDI", systemImage: "waveform.path")
                        .labelStyle(.titleAndIcon)
                    Spacer()
                }
                ForEach(entries.prefix(4)) { entry in
                    HStack {
                        Text(entry.messageDescription)
                            .font(.subheadline)
                        Spacer()
                        Text(entry.timestamp, style: .time)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel("\(entry.messageDescription) at \(entry.timestamp.formatted(date: .omitted, time: .standard))")
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }
}
