import DMVariableBlurView
import SwiftUI

/// A blur over stripes that the launch arguments configure, shown with
/// `-uiTestScene configured`. `launch-example` of DMDevKit saves a picture of it.
///
/// A value that the library rejects leaves the plain blur of the system, which a picture would
/// take for a right one, so the scene shows the reason as text over it. An argument that cannot
/// be read is shown the same way and draws no blur: the scene never falls back to a default in
/// silence.
struct ConfiguredScene: View {
    let reading: ConfiguredBlurReading

    @State private var failure: DMVariableBlurError?

    var body: some View {
        ZStack {
            StripedBackground()
            switch reading {
            case .blur(let blur):
                makeBlurView(blur)
                    .onFailure { failure = $0 }
                    .allowsHitTesting(false)
                if let failure {
                    report(failure.localizedDescription, identifier: "configured-scene-failure")
                }
            case .problems(let problems):
                report(problems.map(\.message).joined(separator: "\n"), identifier: "configured-scene-problems")
            }
        }
        .ignoresSafeArea()
        .statusBarHidden()
    }

    /// An absent value is left out of the call, so the default of the library applies. The
    /// direction is the exception: the library's default of it is spelled out here, because a
    /// default cannot be forwarded. `Fixtures/API/public-interface.txt` changes with it.
    private func makeBlurView(_ blur: ConfiguredBlur) -> DMVariableBlurView {
        let direction = blur.direction ?? .blurredCenterClearTopBottom()
        switch (blur.maxBlurRadius, blur.startOffset) {
        case let (radius?, offset?):
            return DMVariableBlurView(maxBlurRadius: radius, direction: direction, startOffset: offset)
        case let (radius?, nil):
            return DMVariableBlurView(maxBlurRadius: radius, direction: direction)
        case let (nil, offset?):
            return DMVariableBlurView(direction: direction, startOffset: offset)
        case (nil, nil):
            return DMVariableBlurView(direction: direction)
        }
    }

    private func report(_ text: String, identifier: String) -> some View {
        Text(verbatim: text)
            .font(.body)
            .foregroundStyle(.black)
            .padding()
            .background(Color.white)
            .accessibilityIdentifier(identifier)
    }
}

// MARK: - Previews

#Preview("Configured: top, radius 8") {
    ConfiguredScene(reading: ConfiguredBlur.read(from: ["-maxBlurRadius", "8", "-direction", "top"]))
}

#Preview("Library failure: radius -1") {
    ConfiguredScene(reading: ConfiguredBlur.read(from: ["-maxBlurRadius", "-1"]))
}

#Preview("Wrong argument: direction") {
    ConfiguredScene(reading: ConfiguredBlur.read(from: ["-direction", "diagonal", "-startOffset", "much"]))
}
