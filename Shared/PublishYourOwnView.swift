import SwiftUI

/// The three files, what each holds and where it goes.
struct PublishYourOwnView: View {
    var body: some View {
        Form {
            Section { Text(Copy.publishIntro) }
            ForEach(Copy.files, id: \.path) { file in
                Section {
                    Text(file.path).font(.system(.body, design: .monospaced)).textSelection(.enabled)
                    Text(file.what).foregroundStyle(.secondary)
                }
            }
            Section { Link(Copy.learnMore, destination: URL(string: "https://socialspec.org")!) }
        }
        .formStyle(.grouped)
        .navigationTitle(Copy.publishTitle)
    }
}
