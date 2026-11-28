import SwiftUI
import SocialSpecCore

/// The app's own screen: what SocialSpec is, how to use the share sheet, and a field to look someone up.
struct HomeView: View {
    @State private var query = ""
    @State private var inspecting: InspectRequest?
    @State private var recents: [RecentLookup] = []
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    private let store = RecentLookupStore.shared
    private let router = InspectRouter.shared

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
                if !recents.isEmpty {
                    Section {
                        ForEach(recents) { lookup in
                            Button { inspecting = InspectRequest(text: "@\(lookup.handle)") } label: {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(lookup.title).foregroundStyle(.primary)
                                    Text("@\(lookup.handle)").font(.caption).foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button(role: .destructive) { remove(lookup) } label: {
                                    Label("Remove", systemImage: "trash")
                                }
                            }
                        }
                        .onDelete { offsets in offsets.map { recents[$0] }.forEach(remove) }
                    } header: {
                        HStack {
                            Text(Copy.recentTitle)
                            Spacer()
                            Button(Copy.recentClear, action: clearRecents)
                                .font(.caption)
                                .textCase(nil)
                        }
                    } footer: {
                        Text(Copy.recentNote)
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
            .onAppear(perform: reloadRecents)
            .onChange(of: router.pending?.id, initial: true) { _, _ in
                if let request = router.pending { inspecting = request; router.pending = nil }
            }
            .onChange(of: scenePhase) { _, phase in if phase == .active { reloadRecents() } }
            #if DEBUG
            .task(openFromLaunchArguments)
            #endif
            .sheet(item: $inspecting, onDismiss: reloadRecents) { request in
                InspectorView(model: model(for: request), onClose: { inspecting = nil })
                    #if os(macOS)
                    .frame(minWidth: 440, minHeight: 600)
                    #endif
            }
        }
    }

    private func model(for request: InspectRequest) -> InspectorModel {
        let model = InspectorModel(input: [request.text], loader: .live)
        model.preferredTab = request.tab
        return model
    }

    #if DEBUG
    /// Debug builds only, for screenshots: `-inspect @user@server` opens that profile at launch, and
    /// `-inspectTab following` (blog, about, following, contact) picks the tab it opens on.
    private func openFromLaunchArguments() async {
        let defaults = UserDefaults.standard
        guard inspecting == nil, let text = defaults.string(forKey: "inspect") else { return }
        inspecting = InspectRequest(text: text, tab: defaults.string(forKey: "inspectTab").flatMap(InspectorTab.init))
    }
    #endif

    private func reloadRecents() {
        recents = store?.all() ?? []
    }

    private func remove(_ lookup: RecentLookup) {
        store?.remove(handle: lookup.handle)
        reloadRecents()
    }

    private func clearRecents() {
        store?.clear()
        reloadRecents()
    }

    private func inspect() {
        guard canInspect else { return }
        inspecting = InspectRequest(text: query.trimmingCharacters(in: .whitespacesAndNewlines))
    }
}

struct InspectRequest: Identifiable {
    let id = UUID()
    let text: String
    /// The tab to open on, when not the first.
    var tab: InspectorTab? = nil
}
