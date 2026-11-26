import Foundation
@testable import KeyboardViews
import XCTest

final class TurnFlickCoreTests: XCTestCase {
    /// Builds trajectory points from token moves, mirroring the reference
    /// implementation's tests (step = 10pt, segment = 40pt).
    private func polyline(_ moves: [TurnFlickCore.Token], step: CGFloat = 10, segment: CGFloat = 40) -> [CGPoint] {
        var points: [CGPoint] = [.zero]
        var x: CGFloat = 0
        var y: CGFloat = 0
        for move in moves {
            let dx: CGFloat
            let dy: CGFloat
            switch move {
            case .l: dx = -1; dy = 0
            case .r: dx = 1; dy = 0
            case .u: dx = 0; dy = -1
            case .d: dx = 0; dy = 1
            }
            for _ in 0 ..< Int(segment / step) {
                x += dx * step
                y += dy * step
                points.append(CGPoint(x: x, y: y))
            }
        }
        return points
    }

    /// Same 16 cases as the reference implementation (TurnFlickCore.py).
    func test_strokeInterpretation() {
        let cases: [(row: String, moves: [TurnFlickCore.Token], expected: String)] = [
            ("か", [], "か"),                    // tap
            ("か", [.l], "き"),                  // plain flick
            ("か", [.u], "く"),
            ("か", [.r], "け"),
            ("か", [.d], "こ"),
            ("あ", [.u], "う"),
            ("か", [.l, .d, .r, .l], "ぎょう"),  // canonical GoodsPress case
            ("か", [.l, .r, .l], "きょう"),      // no dakuten, R = ょ, L = う
            ("か", [.l, .r], "きょ"),
            ("さ", [.l, .d, .r], "じょ"),        // dakuten + youon
            ("は", [.l, .u, .r, .l], "ぴょう"),  // handakuten + youon + chouon
            ("な", [.l, .d], "にゅ"),            // non-voiceable row: D = ゅ
            ("ま", [.l, .u], "みゃ"),            // non-voiceable row: U = ゃ
            ("か", [.d, .l], "こう"),            // renboin (o-dan)
            ("か", [.u, .l], "くう"),            // renboin (u-dan)
            ("た", [.l, .d], "ぢ"),              // dakuten only (i-dan, D)
        ]
        for (row, moves, expected) in cases {
            XCTAssertEqual(
                TurnFlickCore.stroke(row: row, points: polyline(moves)),
                expected,
                "row: \(row), moves: \(moves)"
            )
        }
    }
}
