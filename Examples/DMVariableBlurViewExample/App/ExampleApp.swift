import SwiftUI

@main
struct ExampleApp: App {
    var body: some Scene {
        WindowGroup {
            switch UITestSceneSelection.read(from: ProcessInfo.processInfo.arguments) {
            case .gallery:
                GalleryView()
            case .scene(let scene):
                scene.view
            case .unknown(let name):
                UnknownSceneView(name: name)
            }
        }
    }
}
