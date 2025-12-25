#if os(macOS)
import Cocoa
import MetalKit

class InfoOverlay: NSView {
    
    private var scene: Scene?
    
    init(frame: NSRect, scene: Scene) {
        super.init(frame: frame)
        self.scene = scene
        setupOverlay()
    }
    
    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupOverlay()
    }
    
    private func setupOverlay() {
        wantsLayer = true
        layer?.backgroundColor = NSColor.clear.cgColor
        // Make overlay non-interactive so mouse events pass through to MTKView
        isHidden = false
    }
    
    override func hitTest(_ point: NSPoint) -> NSView? {
        // Allow mouse events to pass through to the MTKView below
        return nil
    }
    
    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        
        // Draw semi-transparent background
        context.setFillColor(NSColor.black.withAlphaComponent(0.6).cgColor)
        context.fill(NSRect(x: 10, y: bounds.height - 200, width: 300, height: 190))
        
        // Draw text
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.monospacedSystemFont(ofSize: 12, weight: .regular),
            .foregroundColor: NSColor.white
        ]
        
        var yOffset: CGFloat = bounds.height - 30
        let lineHeight: CGFloat = 20
        
        let lines = [
            "Deferred Lighting Engine",
            "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━",
            "FPS: \(String(format: "%.1f", scene?.averageFPS ?? 0))",
            "Lights: 2000 Point Lights",
            "Shadows: Real-time",
            "",
            "Controls:",
            "  Mouse Drag: Rotate Camera",
            "  Scroll: Zoom In/Out",
            "  ↑/↓: Scale Model",
            "  WASD: Move Target",
            "  Q/E: Move Up/Down"
        ]
        
        for line in lines {
            let attributedString = NSAttributedString(string: line, attributes: attributes)
            attributedString.draw(at: NSPoint(x: 20, y: yOffset))
            yOffset -= lineHeight
        }
    }
    
    func update() {
        needsDisplay = true
    }
}
#endif // os(macOS)

