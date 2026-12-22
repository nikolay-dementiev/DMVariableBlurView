import SwiftUI

/// What the app shows when `-uiTestScene` names a scene that does not exist. A picture of
/// the gallery would pass for the scene that was asked.
struct UnknownSceneView: View {
    let name: String

    var body: some View {
        Text(verbatim: UITestSceneSelection.message(forUnknown: name))
            .accessibilityIdentifier("unknown-scene")
            .padding()
    }
}

// MARK: - Previews

#Preview("Unknown scene") {
    UnknownSceneView(name: "apperance")
}

#Preview("Scene argument without a name") {
    UnknownSceneView(name: "")
}
