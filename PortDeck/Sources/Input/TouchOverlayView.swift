import UIKit

/// Multi-touch control surface: floating move stick (left half), swipe-look (right half),
/// draggable/resizable buttons, and an edit mode that saves the layout.
final class TouchOverlayView: UIView {
    var layout: TouchLayout = .standard {
        didSet { if !suppressLayoutSync { syncLayers() } }
    }
    /// Set while a drag moves a single element, so the whole overlay is not rebuilt per touch event.
    private var suppressLayoutSync = false
    var onEvent: ((InputEvent) -> Void)?
    var onLayoutChanged: ((TouchLayout) -> Void)?
    var onSelectionChanged: ((String?) -> Void)?

    var isEditing = false {
        didSet {
            guard oldValue != isEditing else { return }
            releaseAll()
            if !isEditing { selectedID = nil }
            refresh()
        }
    }
    var controlsOpacity: CGFloat = 0.55 {
        // SwiftUI re-applies settings on every state change; skip the rebuild when nothing changed.
        didSet { if oldValue != controlsOpacity { refresh() } }
    }
    var lookSensitivity: Float = 1.0
    var adsToggle = false

    private enum Role {
        case button(String)
        case stick
        case look
        case drag(String)
    }

    private let baseRadius: CGFloat = 34
    private let stickRadius: CGFloat = 60
    private var shapes: [String: CAShapeLayer] = [:]
    private var labels: [String: CATextLayer] = [:]
    private let stickBase = CAShapeLayer()
    private let stickThumb = CAShapeLayer()
    private var pressed = Set<String>()
    private var toggled = Set<String>()
    private var roles: [UITouch: Role] = [:]
    private var lastPoint: [UITouch: CGPoint] = [:]
    private var stickTouch: UITouch?
    private var stickOrigin: CGPoint = .zero
    private var selectedID: String? {
        didSet {
            guard oldValue != selectedID else { return }
            onSelectionChanged?(selectedID)
            refresh()
        }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        commonInit()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        commonInit()
    }

    private func commonInit() {
        isMultipleTouchEnabled = true
        backgroundColor = .clear
        stickBase.path = UIBezierPath(ovalIn: CGRect(x: -stickRadius, y: -stickRadius,
                                                     width: stickRadius * 2, height: stickRadius * 2)).cgPath
        stickThumb.path = UIBezierPath(ovalIn: CGRect(x: -26, y: -26, width: 52, height: 52)).cgPath
        stickBase.fillColor = UIColor.white.withAlphaComponent(0.12).cgColor
        stickBase.strokeColor = UIColor.white.withAlphaComponent(0.5).cgColor
        stickBase.lineWidth = 1.5
        stickThumb.fillColor = UIColor.white.withAlphaComponent(0.45).cgColor
        for l in [stickBase, stickThumb] {
            l.isHidden = true
            l.zPosition = 10
            layer.addSublayer(l)
        }
        syncLayers()
    }

    // MARK: Layers

    private func syncLayers() {
        let ids = Set(layout.elements.map { $0.id })
        if ids != Set(shapes.keys) {
            shapes.values.forEach { $0.removeFromSuperlayer() }
            shapes = [:]
            labels = [:]
            for el in layout.elements {
                let s = CAShapeLayer()
                let t = CATextLayer()
                t.string = el.label
                t.alignmentMode = .center
                t.contentsScale = UIScreen.main.scale
                s.addSublayer(t)
                layer.addSublayer(s)
                shapes[el.id] = s
                labels[el.id] = t
            }
        }
        refresh()
    }

    private func refresh() {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        for el in layout.elements {
            guard let s = shapes[el.id], let t = labels[el.id] else { continue }
            let r = baseRadius * el.scale
            s.path = UIBezierPath(ovalIn: CGRect(x: -r, y: -r, width: r * 2, height: r * 2)).cgPath
            s.position = center(of: el)
            let active = pressed.contains(el.id) || toggled.contains(el.id)
            s.fillColor = UIColor.white.withAlphaComponent(controlsOpacity * (active ? 0.9 : 0.28)).cgColor
            let selected = isEditing && el.id == selectedID
            s.strokeColor = (selected ? UIColor.systemYellow : UIColor.white.withAlphaComponent(controlsOpacity)).cgColor
            s.lineWidth = selected ? 3 : 1.5
            let fs = max(9, 11 * el.scale)
            t.fontSize = fs
            t.frame = CGRect(x: -r, y: -fs / 2 - 1, width: r * 2, height: fs + 2)
            t.foregroundColor = UIColor.white.withAlphaComponent(min(1, controlsOpacity + 0.3)).cgColor
        }
        CATransaction.commit()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        refresh()
    }

    private func center(of el: TouchElement) -> CGPoint {
        CGPoint(x: el.x * bounds.width, y: el.y * bounds.height)
    }

    private func element(at p: CGPoint) -> TouchElement? {
        var best: (TouchElement, CGFloat)?
        for el in layout.elements {
            let c = center(of: el)
            let d = hypot(p.x - c.x, p.y - c.y)
            if d <= baseRadius * el.scale * 1.15, d < (best?.1 ?? .greatestFiniteMagnitude) {
                best = (el, d)
            }
        }
        return best?.0
    }

    // MARK: Touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches {
            let p = t.location(in: self)
            lastPoint[t] = p
            if isEditing {
                if let el = element(at: p) {
                    roles[t] = .drag(el.id)
                    selectedID = el.id
                } else {
                    selectedID = nil
                }
                continue
            }
            if let el = element(at: p) {
                press(el, touch: t)
            } else if p.x < bounds.width * 0.5 && stickTouch == nil {
                stickTouch = t
                stickOrigin = p
                roles[t] = .stick
                setStick(visible: true, thumbOffset: .zero)
            } else {
                roles[t] = .look
            }
        }
        refresh()
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        for t in touches {
            let p = t.location(in: self)
            let prev = lastPoint[t] ?? p
            lastPoint[t] = p
            switch roles[t] {
            case .drag(let id)?:
                moveElement(id, to: p)
            case .stick?:
                updateStick(to: p)
            case .look?:
                sendLook(from: prev, to: p)
            case .button(let id)?:
                // A swipe that starts on FIRE or ADS keeps turning the view.
                if let el = layout.elements.first(where: { $0.id == id }), el.button == .rt || el.button == .lt {
                    sendLook(from: prev, to: p)
                }
            case nil:
                break
            }
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { finish(touches) }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { finish(touches) }

    private func press(_ el: TouchElement, touch: UITouch) {
        roles[touch] = .button(el.id)
        if adsToggle && el.button == .lt {
            if toggled.remove(el.id) != nil {
                onEvent?(.button(el.button, false))
            } else {
                toggled.insert(el.id)
                onEvent?(.button(el.button, true))
            }
        } else {
            pressed.insert(el.id)
            onEvent?(.button(el.button, true))
        }
    }

    private func finish(_ touches: Set<UITouch>) {
        for t in touches {
            switch roles[t] {
            case .button(let id)?:
                if let el = layout.elements.first(where: { $0.id == id }), !(adsToggle && el.button == .lt) {
                    pressed.remove(id)
                    onEvent?(.button(el.button, false))
                }
            case .stick?:
                stickTouch = nil
                onEvent?(.axis(.leftStick, 0, 0))
                setStick(visible: false, thumbOffset: .zero)
            default:
                break
            }
            roles[t] = nil
            lastPoint[t] = nil
        }
        refresh()
    }

    /// Mirrors the model's selection (for example after a layout reset).
    func applySelection(_ id: String?) {
        if selectedID != id { selectedID = id }
    }

    /// Releases every held control. Called before the overlay is hidden or edited.
    func releaseAll() {
        for el in layout.elements where pressed.contains(el.id) || toggled.contains(el.id) {
            onEvent?(.button(el.button, false))
        }
        pressed.removeAll()
        toggled.removeAll()
        if stickTouch != nil { onEvent?(.axis(.leftStick, 0, 0)) }
        stickTouch = nil
        setStick(visible: false, thumbOffset: .zero)
        roles.removeAll()
        lastPoint.removeAll()
        refresh()
    }

    // MARK: Helpers

    private func moveElement(_ id: String, to p: CGPoint) {
        guard let i = layout.elements.firstIndex(where: { $0.id == id }),
              bounds.width > 0, bounds.height > 0 else { return }
        suppressLayoutSync = true
        layout.elements[i].x = min(0.97, max(0.03, p.x / bounds.width))
        layout.elements[i].y = min(0.95, max(0.05, p.y / bounds.height))
        suppressLayoutSync = false
        if let shape = shapes[id] {
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            shape.position = center(of: layout.elements[i])
            CATransaction.commit()
        }
        onLayoutChanged?(layout)
    }

    private func updateStick(to p: CGPoint) {
        let dx = p.x - stickOrigin.x
        let dy = p.y - stickOrigin.y
        let len = hypot(dx, dy)
        guard len > 0.001 else {
            onEvent?(.axis(.leftStick, 0, 0))
            return
        }
        let k = min(1, len / stickRadius)
        let nx = dx / len * k
        let ny = dy / len * k
        setStick(visible: true, thumbOffset: CGPoint(x: nx * stickRadius, y: ny * stickRadius))
        onEvent?(.axis(.leftStick, Float(nx), Float(-ny)))
    }

    private func setStick(visible: Bool, thumbOffset: CGPoint) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        stickBase.isHidden = !visible
        stickThumb.isHidden = !visible
        stickBase.position = stickOrigin
        stickThumb.position = CGPoint(x: stickOrigin.x + thumbOffset.x, y: stickOrigin.y + thumbOffset.y)
        CATransaction.commit()
    }

    private func sendLook(from a: CGPoint, to b: CGPoint) {
        onEvent?(.look(Float(b.x - a.x) * lookSensitivity, Float(b.y - a.y) * lookSensitivity))
    }
}
