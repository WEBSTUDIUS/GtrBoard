import SwiftUI

struct CaptureLibraryView: View {
    @ObservedObject var model: AppModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("Models & Cabinet IR").font(.title2.bold())
                Spacer()
                Button("Done") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }

            VStack(alignment: .leading, spacing: 10) {
                Text(model.namName ?? "No NAM model loaded")
                    .font(.headline)
                    .textSelection(.enabled)
                HStack {
                    Button("Load NAM Amp…") { model.importNAM(includesCabinet: false) }
                    Button("Load NAM Amp + Cab…") { model.importNAM(includesCabinet: true) }
                }
                Text("Amp keeps the current cabinet settings. Amp + Cab bypasses Cabinet and IR.")
                    .foregroundStyle(.secondary)
            }

            Divider()

            HStack {
                Button("Load Cabinet IR…") { model.importImpulseResponse() }
                Link("Browse Tone3000 ↗", destination: URL(string: "https://www.tone3000.com/")!)
            }

            if let error = model.modelImportError {
                Text(error).foregroundStyle(.red).textSelection(.enabled)
            }
        }
        .padding(24)
        .frame(width: 475)
    }
}
