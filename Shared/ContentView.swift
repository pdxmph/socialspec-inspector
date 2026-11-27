import SwiftUI

/// Temporary root until the home screen (Task 14): the inspector on a known SocialSpec profile.
struct ContentView: View {
    var body: some View {
        InspectorView(model: InspectorModel(input: ["@mph@hachyderm.io"], loader: .live))
    }
}
