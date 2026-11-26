import Foundation

/// TurnFlickCore — Swift mirror of the reference implementation (TurnFlickCore.py,
/// the executable specification kept outside this repository). Same grammar;
/// keep the two in sync.
///
/// A turn-flick stroke is interpreted from the trajectory points recorded by
/// `UnifiedGenericKeyView` while a flick key is being dragged: the trajectory
/// is tokenised into 4-way direction tokens (L/R/U/D) and the token sequence
/// is interpreted as kana (dakuten turns, youon, renboin, ...).
enum TurnFlickCore {
    enum Token: Equatable {
        case l, r, u, d
    }

    static let rows: [String: [String]] = [
        "あ": ["あ", "い", "う", "え", "お"],
        "か": ["か", "き", "く", "け", "こ"],
        "さ": ["さ", "し", "す", "せ", "そ"],
        "た": ["た", "ち", "つ", "て", "と"],
        "な": ["な", "に", "ぬ", "ね", "の"],
        "は": ["は", "ひ", "ふ", "へ", "ほ"],
        "ま": ["ま", "み", "む", "め", "も"],
        "や": ["や", "", "ゆ", "", "よ"],
        "ら": ["ら", "り", "る", "れ", "ろ"],
        "わ": ["わ", "を", "ん", "ー", ""],
    ]

    static let voiceable: Set<String> = ["か", "さ", "た", "は"]

    static func dakuten(_ kana: String) -> String {
        if kana == "う" { return "ゔ" }
        guard let scalar = kana.unicodeScalars.first else { return kana }
        return String(UnicodeScalar(scalar.value + 1)!)
    }

    static func handakuten(_ kana: String) -> String {
        guard let scalar = kana.unicodeScalars.first else { return kana }
        return String(UnicodeScalar(scalar.value + 2)!)
    }

    /// Tokenise trajectory points (screen coordinates, y grows downward).
    static func tokenize(points: [CGPoint], threshold: CGFloat = 24) -> [Token] {
        guard let first = points.first else { return [] }
        var tokens: [Token] = []
        var start = first
        for point in points.dropFirst() {
            let dx = point.x - start.x
            let dy = point.y - start.y
            if abs(dx) < threshold && abs(dy) < threshold { continue }
            let token: Token = abs(dx) >= abs(dy) ? (dx > 0 ? .r : .l) : (dy > 0 ? .d : .u)
            if tokens.last != token { tokens.append(token) }
            start = point
        }
        return tokens
    }

    static func danIndex(of token: Token?) -> Int {
        switch token {
        case nil: return 0
        case .l: return 1
        case .u: return 2
        case .r: return 3
        case .d: return 4
        }
    }

    /// Interpret one stroke on `row` (e.g. "か") as a kana string.
    static func interpret(row: String, tokens: [Token], curveDakutenNonI: Bool = false) -> String {
        guard let table = rows[row] else { return "" }
        let dan = danIndex(of: tokens.first)
        var kana = table[dan]
        if kana.isEmpty { return "" }
        let rest = Array(tokens.dropFirst())

        // i-dan: youon family (TFEi core)
        if dan == 1 {
            var voiced = false
            var handa = false
            var i = 0
            if let first = rest.first, voiceable.contains(row) {
                if first == .d {
                    kana = dakuten(kana); voiced = true; i = 1
                } else if first == .u, row == "は" {
                    kana = handakuten(kana); handa = true; i = 1
                }
            }
            var youon: String?
            if i < rest.count {
                switch rest[i] {
                case .r: youon = "ょ"; i += 1
                case .u where !voiced && !handa: youon = "ゃ"; i += 1
                case .d: youon = "ゅ"; i += 1
                default: break
                }
            }
            if let youon {
                var out = kana + youon
                if i < rest.count, rest[i] == .l {
                    out += "う"
                }
                return out
            }
            return kana
        }

        // o-dan / u-dan: renboin
        if (dan == 2 || dan == 4), !rest.isEmpty {
            return kana + "う"
        }

        // other dans: optional curve-dakuten experiment (off by default)
        if curveDakutenNonI, let first = rest.first, voiceable.contains(row) {
            if first == .d { return dakuten(kana) }
            if first == .u, row == "は" { return handakuten(kana) }
        }
        return kana
    }

    static func stroke(row: String, points: [CGPoint]) -> String {
        interpret(row: row, tokens: tokenize(points: points))
    }
}

/// Feature flag for the turn-flick integration.
/// v1 uses a compile-time constant; a user-facing setting can replace this later.
enum TurnFlickSettings {
    static let isEnabled = true
}
