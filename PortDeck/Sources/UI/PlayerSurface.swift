import SwiftUI

/// Bridges the UIKit render surface + touch overlay into SwiftUI.
final class PlayerContainerView: UIView {
    let surface = MetalSurfaceView()
    let overlay = TouchOverlayView()
    private weak var model: PlayerModel?
    private var booted = false

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .black
        addSubview(surface)
        addSubview(overlay)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    func bind(_ m: PlayerModel) {
        model = m
        overlay.onEvent = { [weak m] in m?.send($0) }
        overlay.onLayoutChanged = { [weak m] in m?.layout = $0 }
        overlay.onSelectionChanged = { [weak m] in m?.select($0) }
        surface.onDrawableSizeChange = { [weak m] in m?.resize($0) }
    }

    func apply(_ m: PlayerModel) {
        let s = m.settings
        surface.displayMode = s.displayMode
        surface.aspect = s.aspect.ratio
        let adaptive = s.dynamicResolution ? m.dynamicScale : 1.0
        let effective = min(s.resolutionScale, max(0.35, s.resolutionScale * adaptive))
        surface.resolutionScale = CGFloat(effective)
        overlay.controlsOpacity = CGFloat(s.touchOpacity)
        overlay.lookSensitivity = Float(s.lookSensitivity)
        overlay.adsToggle = s.adsMode == .tap
        overlay.isEditing = m.editing
        overlay.applySelection(m.selectedID)
        if overlay.layout != m.layout { overlay.layout = m.layout }

        let hide = m.gamepadConnected && s.hideTouchWithGamepad && !m.editing
        if hide && !overlay.isHidden { overlay.releaseAll() }
        overlay.isHidden = hide
        overlay.isUserInteractionEnabled = !hide
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        surface.frame = bounds
        overlay.frame = bounds
        guard !booted, bounds.width > 0, bounds.height > 0 else { return }
        booted = true
        surface.updateDrawableSize()
        let layer = surface.metalLayer
        DispatchQueue.main.async { [weak self] in
            self?.model?.boot(layer: layer)
        }
    }
}

struct PlayerSurface: UIViewRepresentable {
    @ObservedObject var model: PlayerModel

    func makeUIView(context: Context) -> PlayerContainerView {
        let v = PlayerContainerView()
        v.bind(model)
        return v
    }

    func updateUIView(_ view: PlayerContainerView, context: Context) {
        view.apply(model)
    }
}
