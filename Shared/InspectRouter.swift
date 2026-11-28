import Observation

/// Hands a lookup from outside the home screen (the Shortcuts action) to the home screen, which opens it.
@MainActor @Observable
final class InspectRouter {
    static let shared = InspectRouter()
    var pending: InspectRequest?
}
