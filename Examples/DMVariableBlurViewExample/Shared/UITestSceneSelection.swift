/// The scenes that the launch argument `-uiTestScene <name>` can show.
enum UITestScene: String, CaseIterable {
    /// Stripes under a blur of the top 70 % of the screen, and a button that switches the
    /// app to the dark appearance.
    case appearance
    /// A button under a full blur that lets touches through with `.allowsHitTesting(false)`.
    case passThrough
    /// The same button under a full blur that keeps its default and takes touches.
    case blocking
    /// A blur over stripes that the launch arguments `-maxBlurRadius`, `-direction`,
    /// `-centerBand` and `-startOffset` configure.
    case configured
}

/// What the launch arguments ask the app to show.
///
/// A scene name that no scene has is a selection of its own: the app shows which name it
/// did not know, because a gallery in its place would be taken for the scene that was asked.
enum UITestSceneSelection: Equatable {
    /// No `-uiTestScene` argument: the gallery.
    case gallery
    case scene(UITestScene)
    /// The name after `-uiTestScene`, empty when the argument is the last one.
    case unknown(name: String)

    static let argument = "-uiTestScene"

    static func read(from arguments: [String]) -> UITestSceneSelection {
        guard let index = arguments.firstIndex(of: argument) else {
            return .gallery
        }
        let name = arguments.indices.contains(index + 1) ? arguments[index + 1] : ""
        guard let scene = UITestScene(rawValue: name) else {
            return .unknown(name: name)
        }
        return .scene(scene)
    }

    /// The text of the screen that stands in for an unknown scene.
    static func message(forUnknown name: String) -> String {
        let known = UITestScene.allCases.map(\.rawValue).joined(separator: ", ")
        let asked = name.isEmpty ? "\(argument) has no scene name" : "Unknown scene \"\(name)\""
        return "\(asked). Known scenes: \(known)."
    }
}
