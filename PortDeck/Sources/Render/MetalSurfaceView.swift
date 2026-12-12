import UIKit
import QuartzCore

/// A view backed by a CAMetalLayer. Cores render into `metalLayer`; this view decides the
/// drawable size (resolution scale + aspect) and whether the result is fitted or filled.
final class MetalSurfaceView: UIView {
    override class var layerClass: AnyClass { CAMetalLayer.self }
    var metalLayer: CAMetalLayer { layer as! CAMetalLayer }

    var onDrawableSizeChange: ((CGSize) -> Void)?

    var displayMode: DisplayMode = .fit {
        didSet {
            guard oldValue != displayMode else { return }
            metalLayer.contentsGravity = displayMode == .fit ? .resizeAspect : .resizeAspectFill
        }
    }
    var aspect: CGFloat? {
        didSet { if oldValue != aspect { updateDrawableSize() } }
    }
    var resolutionScale: CGFloat = 1 {
        didSet { if oldValue != resolutionScale { updateDrawableSize() } }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .black
        metalLayer.contentsGravity = .resizeAspect
        metalLayer.masksToBounds = true
        // Opaque layers skip alpha blending in the compositor, which matters when the drawable is
        // scaled to the screen every frame.
        metalLayer.isOpaque = true
        isUserInteractionEnabled = false
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func layoutSubviews() {
        super.layoutSubviews()
        updateDrawableSize()
    }

    func updateDrawableSize() {
        guard bounds.width > 0, bounds.height > 0 else { return }
        let scale = (window?.screen.scale ?? UIScreen.main.scale) * resolutionScale
        var w = bounds.width * scale
        var h = bounds.height * scale
        if let aspect {
            if w / h > aspect { w = h * aspect } else { h = w / aspect }
        }
        let size = CGSize(width: max(2, w.rounded()), height: max(2, h.rounded()))
        guard size != metalLayer.drawableSize else { return }
        metalLayer.drawableSize = size
        onDrawableSizeChange?(size)
    }
}
