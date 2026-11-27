import SwiftUI
import SocialSpecCore

/// The app's own screen: what SocialSpec is, how to use the share sheet, and a field to look someone up.
struct HomeView: View {
    @State private var query = ""
    @State private var inspecting: InspectRequest?
    @Environment(\.openURL) private var openURL

    private var canInspect: Bool { ProfileLink.parse(query) != nil }

    var body: some View {
        NavigationStack {
            Form {
                Section(Copy.pasteTitle) {
                    HStack {
                        TextField(Copy.pastePlaceholder, text: $query)
                            .autocorrectionDisabled()
                            #if os(iOS)
                            .textInputAutocapitalization(.never)
                            .keyboardType(.URL)
                            #endif
                            .onSubmit(inspect)
                        Button(Copy.inspect, action: inspect)
                            .disabled(!canInspect)
                    }
                }
                Section(Copy.howTitle) {
                    ForEach(Array(Copy.howSteps.enumerated()), id: \.offset) { i, step in
                        Label(step, systemImage: "\(i + 1).circle")
                    }
                    Text(Copy.howNote).foregroundStyle(.secondary)
                }
                Section(Copy.whatTitle) {
                    Text(Copy.what)
                    NavigationLink(Copy.publishTitle) { PublishYourOwnView() }
                    Link(Copy.learnMore, destination: URL(string: "https://socialspec.org")!)
                }
            }
            .formStyle(.grouped)
            .navigationTitle("SocialSpec Inspector")
            .sheet(item: $inspecting) { request in
                InspectorView(model: InspectorModel(input: [request.text], loader: .live),
                              onClose: { inspecting = nil })
                    #if os(macOS)
                    .frame(minWidth: 440, minHeight: 600)
                    #endif
            }
        }
    }

    private func inspect() {
        guard canInspect else { return }
        inspecting = InspectRequest(text: query.trimmingCharacters(in: .whitespacesAndNewlines))
    }
}

struct InspectRequest: Identifiable {
    let id = UUID()
    let text: String
}
