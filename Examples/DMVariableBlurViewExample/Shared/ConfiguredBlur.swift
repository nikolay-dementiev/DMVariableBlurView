import CoreFoundation
import DMVariableBlurView

/// The blur that `-uiTestScene configured` asks for, read from the launch arguments.
///
/// A value that is absent stays `nil` and the scene leaves it to the default of the library.
/// A value that is present goes to the library as it is, invalid ones included: the library
/// reports them, and the scene shows that report.
struct ConfiguredBlur: Equatable {
    var maxBlurRadius: CGFloat?
    var direction: DMVariableBlurDirection?
    var startOffset: CGFloat?
}

/// An argument of the configured scene that cannot be read. The text names the argument and
/// the value it has, so a picture that shows it tells what to change.
enum ConfiguredBlurProblem: Equatable {
    /// The argument is the last one: no value follows it.
    case missingValue(argument: String)
    case notANumber(argument: String, value: String)
    case unknownDirection(String)
    /// `-centerBand` belongs to the center direction only.
    case centerBandWithoutCenterDirection(direction: String)

    var message: String {
        switch self {
        case .missingValue(let argument):
            "\(argument) has no value"
        case .notANumber(let argument, let value):
            "\(argument) is \"\(value)\", which is not a number"
        case .unknownDirection(let value):
            "-direction is \"\(value)\", which is none of \(ConfiguredBlur.directionNames.joined(separator: ", "))"
        case .centerBandWithoutCenterDirection(let direction):
            "-centerBand is given with -direction \"\(direction)\", but a center band needs -direction center"
        }
    }
}

/// The result of reading the arguments: the blur, or every argument that is wrong.
enum ConfiguredBlurReading: Equatable {
    case blur(ConfiguredBlur)
    case problems([ConfiguredBlurProblem])
}

extension ConfiguredBlur {
    static let directionNames = ["top", "bottom", "center", "full"]

    /// Reads `-maxBlurRadius`, `-direction`, `-centerBand` and `-startOffset`. An argument
    /// takes the next element as its value, whatever that element is.
    static func read(from arguments: [String]) -> ConfiguredBlurReading {
        var reader = Reader(arguments: arguments)
        let maxBlurRadius = reader.number(after: "-maxBlurRadius")
        let startOffset = reader.number(after: "-startOffset")
        let centerBand = reader.number(after: "-centerBand")
        let direction = reader.direction(after: "-direction", centerBand: centerBand)
        guard reader.problems.isEmpty else { return .problems(reader.problems) }
        return .blur(ConfiguredBlur(maxBlurRadius: maxBlurRadius.value, direction: direction, startOffset: startOffset.value))
    }
}

// MARK: - Reader

private struct Reader {
    /// A number argument: whether it was given at all, and its value when it could be read.
    struct Number {
        var isGiven = false
        var value: CGFloat?
    }

    let arguments: [String]
    private(set) var problems: [ConfiguredBlurProblem] = []

    init(arguments: [String]) {
        self.arguments = arguments
    }

    mutating func number(after name: String) -> Number {
        guard let index = arguments.firstIndex(of: name) else { return Number() }
        guard arguments.indices.contains(index + 1) else {
            problems.append(.missingValue(argument: name))
            return Number(isGiven: true)
        }
        let text = arguments[index + 1]
        guard let number = Double(text) else {
            problems.append(.notANumber(argument: name, value: text))
            return Number(isGiven: true)
        }
        return Number(isGiven: true, value: CGFloat(number))
    }

    /// The direction the arguments name, `nil` when they name none. Without `-direction` a
    /// given `-centerBand` still applies: the center band is the default direction.
    mutating func direction(after name: String, centerBand: Number) -> DMVariableBlurDirection? {
        guard let index = arguments.firstIndex(of: name) else {
            return centerBand.value.map { .blurredCenterClearTopBottom(centerBandProportion: $0) }
        }
        guard arguments.indices.contains(index + 1) else {
            problems.append(.missingValue(argument: name))
            return nil
        }
        let text = arguments[index + 1]
        switch text {
        case "top":
            return withoutBand(.blurredTopClearBottom, named: text, centerBand: centerBand)
        case "bottom":
            return withoutBand(.blurredBottomClearTop, named: text, centerBand: centerBand)
        case "center":
            return centerBand.value.map { .blurredCenterClearTopBottom(centerBandProportion: $0) }
                ?? .blurredCenterClearTopBottom()
        case "full":
            return withoutBand(.blurredFully, named: text, centerBand: centerBand)
        default:
            problems.append(.unknownDirection(text))
            return nil
        }
    }

    /// A direction that has no band: a given `-centerBand` contradicts it.
    private mutating func withoutBand(
        _ direction: DMVariableBlurDirection,
        named name: String,
        centerBand: Number
    ) -> DMVariableBlurDirection {
        if centerBand.isGiven {
            problems.append(.centerBandWithoutCenterDirection(direction: name))
        }
        return direction
    }
}
