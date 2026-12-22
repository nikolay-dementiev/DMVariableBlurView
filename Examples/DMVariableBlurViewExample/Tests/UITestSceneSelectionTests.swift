import XCTest

/// What the app shows for the launch arguments: the gallery, a scene, or the name of a scene
/// it does not have.
final class UITestSceneSelectionTests: XCTestCase {
    func test_read_noSceneArgument_isTheGallery() {
        XCTAssertEqual(UITestSceneSelection.read(from: []), .gallery, "no arguments")
        XCTAssertEqual(
            UITestSceneSelection.read(from: ["-maxBlurRadius", "6"]),
            .gallery,
            "arguments of other kinds do not choose a scene"
        )
    }

    func test_read_everyKnownName_isThatScene() {
        for scene in UITestScene.allCases {
            XCTAssertEqual(
                UITestSceneSelection.read(from: ["-uiTestScene", scene.rawValue]),
                .scene(scene),
                "the name \(scene.rawValue)"
            )
        }
    }

    func test_read_unknownName_isUnknownWithThatName_notTheGallery() {
        let selection = UITestSceneSelection.read(from: ["-uiTestScene", "apperance"])

        XCTAssertEqual(selection, .unknown(name: "apperance"))
    }

    func test_read_sceneArgumentWithoutName_isUnknownWithAnEmptyName() {
        let selection = UITestSceneSelection.read(from: ["-uiTestScene"])

        XCTAssertEqual(selection, .unknown(name: ""))
    }

    func test_message_unknownName_namesItAndEveryKnownScene() {
        let message = UITestSceneSelection.message(forUnknown: "apperance")

        XCTAssertTrue(message.contains("\"apperance\""), "the unknown name: \(message)")
        for scene in UITestScene.allCases {
            XCTAssertTrue(message.contains(scene.rawValue), "the known scene \(scene.rawValue): \(message)")
        }
    }

    func test_message_emptyName_saysThatTheNameIsMissing() {
        let message = UITestSceneSelection.message(forUnknown: "")

        XCTAssertTrue(message.contains("no scene name"), "the missing name is said: \(message)")
        XCTAssertFalse(message.contains("\"\""), "no empty quotes: \(message)")
    }
}
