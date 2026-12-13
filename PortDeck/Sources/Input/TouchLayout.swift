import Foundation
import CoreGraphics

struct TouchElement: Codable, Identifiable, Equatable {
    var id: String
    var label: String
    var button: GameButton
    /// Centre, as a fraction of the screen (0...1).
    var x: CGFloat
    var y: CGFloat
    var scale: CGFloat = 1
}

struct TouchLayout: Codable, Equatable {
    var elements: [TouchElement]

    /// Repairs imported or older layouts before presenting controls to the player.
    func sanitized() -> TouchLayout {
        var seen = Set<String>()
        let repaired = elements.compactMap { element -> TouchElement? in
            guard !element.id.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
                  seen.insert(element.id).inserted else { return nil }
            var value = element
            value.x = min(0.98, max(0.02, value.x))
            value.y = min(0.98, max(0.02, value.y))
            value.scale = min(2.0, max(0.5, value.scale))
            if value.label.isEmpty { value.label = value.button.rawValue.description.uppercased() }
            return value
        }
        return repaired.isEmpty ? .standard : TouchLayout(elements: repaired)
    }

    /// Default shooter-style layout. Movement is a floating stick on the left half,
    /// look is a swipe on the right half, so neither needs an element here.
    static var standard: TouchLayout {
        func e(_ id: String, _ label: String, _ b: GameButton,
               _ x: CGFloat, _ y: CGFloat, _ s: CGFloat = 1) -> TouchElement {
            TouchElement(id: id, label: label, button: b, x: x, y: y, scale: s)
        }
        return TouchLayout(elements: [
            e("fire", "FIRE", .rt, 0.88, 0.45, 1.2),
            e("ads", "ADS", .lt, 0.76, 0.62),
            e("jump", "JUMP", .a, 0.93, 0.72),
            e("crouch", "CROUCH", .b, 0.85, 0.87),
            e("reload", "RELOAD", .x, 0.68, 0.84),
            e("swap", "SWAP", .y, 0.76, 0.28),
            e("frag", "FRAG", .rb, 0.64, 0.14, 0.8),
            e("tac", "TAC", .lb, 0.34, 0.14, 0.8),
            e("knife", "KNIFE", .r3, 0.95, 0.22, 0.8),
            e("sprint", "SPRINT", .l3, 0.10, 0.82, 0.9),
            e("pause", "II", .start, 0.52, 0.08, 0.7),
            e("score", "SCORE", .select, 0.43, 0.08, 0.7),
            e("up", "▲", .dpadUp, 0.50, 0.70, 0.6),
            e("down", "▼", .dpadDown, 0.50, 0.92, 0.6),
            e("left", "◀", .dpadLeft, 0.44, 0.81, 0.6),
            e("right", "▶", .dpadRight, 0.56, 0.81, 0.6)
        ])
    }
}
