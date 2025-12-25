/*
See the LICENSE.txt file for this sample’s licensing information.

Abstract:
Cross-platform view controller
*/

#if os(iOS) || os(tvOS)
import UIKit
typealias PlatformViewController = UIViewController
#else
import AppKit
typealias PlatformViewController = NSViewController
#endif

import MetalKit

#if os(macOS)
// InfoOverlay class for macOS only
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
        isHidden = false
    }
    
    override func hitTest(_ point: NSPoint) -> NSView? {
        // Always return nil to allow mouse events to pass through to the MTKView below
        // This makes the overlay completely transparent to mouse events
        return nil
    }
    
    override var acceptsFirstResponder: Bool {
        return false
    }
    
    override var mouseDownCanMoveWindow: Bool {
        return false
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
            "  ←/→: Turn Left/Right",
            "  ↑/↓: Look Up/Down",
            "  +/-: Scale Model",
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
#endif

class ViewController: PlatformViewController {
    
    var renderView: MTKView!
    
    var renderer: Renderer!
    var scene: Scene!
    
    #if os(macOS)
    var infoOverlay: InfoOverlay!
    #endif
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        guard let device = MTLCreateSystemDefaultDevice() else {
            fatalError("Unable to create default Metal Device")
        }
        
        renderView = MTKView(frame: view.frame, device: device)
        renderView.translatesAutoresizingMaskIntoConstraints = false
        
        #if os(macOS)
        // Enable mouse tracking for camera controls
        renderView.wantsLayer = true
        // Ensure the view can receive mouse events
        renderView.acceptsTouchEvents = false  // Not needed for mouse
        // Make sure mouse events are enabled
        print("MTKView setup: frame=\(renderView.frame), acceptsTouchEvents=\(renderView.acceptsTouchEvents)")
        #endif
        
        view.addSubview(renderView)
        NSLayoutConstraint.activate([
            renderView.topAnchor.constraint(equalTo: view.topAnchor),
            renderView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            renderView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            renderView.bottomAnchor.constraint(equalTo: view.bottomAnchor)])
        
        // Set the pixel formats of the render destination.
        renderView.depthStencilPixelFormat = .depth32Float_stencil8
        renderView.colorPixelFormat = .bgra8Unorm_srgb
        
        scene = Scene(device: device)
        
        #if os(macOS)
        // Ensure renderView can receive mouse and keyboard events
        // The extension handles acceptsFirstResponder, but we need to make it first responder
        #if os(macOS)
        DispatchQueue.main.async {
            self.renderView.window?.makeFirstResponder(self.renderView)
            print("Attempted to make renderView first responder, acceptsFirstResponder=\(self.renderView.acceptsFirstResponder)")
        }
        #endif
        
        // Add info overlay AFTER renderView so it's on top but doesn't block mouse events
        // The overlay's hitTest returns nil, so events pass through
        infoOverlay = InfoOverlay(frame: view.bounds, scene: scene)
        infoOverlay.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(infoOverlay)
        NSLayoutConstraint.activate([
            infoOverlay.topAnchor.constraint(equalTo: view.topAnchor),
            infoOverlay.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            infoOverlay.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            infoOverlay.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        
        // Overlay is visible - hitTest returns nil so events pass through
        
        print("Setup complete: renderView acceptsFirstResponder=\(renderView.acceptsFirstResponder)")
        #endif

        if useSinglePassDeferred {
            renderer = SinglePassDeferredRenderer(device: device,
                                                scene: scene,
                                                renderDestination: renderView) { [weak self] in
                
                guard let strongSelf = self else { return }
                                        
                if !strongSelf.renderView.isPaused {
                    strongSelf.scene.update()
                    #if os(macOS)
                    strongSelf.infoOverlay.update()
                    #endif
                }
            }
        } else {
            
            renderer = TraditionalDeferredRenderer(device: device,
                                                   scene: scene,
                                            renderDestination: renderView) { [weak self] in
                
                guard let strongSelf = self else { return }
                                        
                if !strongSelf.renderView.isPaused {
                    strongSelf.scene.update()
                    #if os(macOS)
                    strongSelf.infoOverlay.update()
                    #endif
                }
            }
        }
        
        // Getter for the currentDrawable, note that this is optional.
        // The renderer does not need to draw to a drawable, it could draw to an offscreen texture instead.
        renderer.getCurrentDrawable = { [weak self] in
            self?.renderView.currentDrawable
        }
        
        // Called when the drawable size changes, again, this is optional.
        // The renderer does not need to draw to a drawable, it could draw to an offscreen texture instead.
        renderer.drawableSizeWillChange = drawableSizeWillChange
        
        renderer.mtkView(renderView, drawableSizeWillChange: renderView.drawableSize)
        
        // The renderer serves as the MTKViewDelegate.
        renderView.delegate = renderer
        
        // Set up keyboard monitoring for macOS
        #if os(macOS)
        setupKeyboardMonitoring()
        
        // Make renderView first responder after view appears
        DispatchQueue.main.async {
            self.view.window?.makeFirstResponder(self.renderView)
            print("Made renderView first responder, acceptsFirstResponder=\(self.renderView.acceptsFirstResponder)")
        }
        #endif
    }
    
    #if os(macOS)
    override func viewDidAppear() {
        super.viewDidAppear()
        // Ensure renderView becomes first responder when view appears
        // Try multiple times to ensure it works
        DispatchQueue.main.async {
            if let window = self.view.window {
                window.makeFirstResponder(self.renderView)
                print("viewDidAppear: Made renderView first responder, acceptsFirstResponder=\(self.renderView.acceptsFirstResponder)")
                // Also try clicking on the view to make it first responder
                if !self.renderView.acceptsFirstResponder {
                    print("WARNING: renderView still not accepting first responder")
                }
            }
        }
    }
    
    override func viewWillAppear() {
        super.viewWillAppear()
        // Try to make first responder earlier
        DispatchQueue.main.async {
            self.view.window?.makeFirstResponder(self.renderView)
        }
    }
    #endif
    
    #if os(macOS)
    private var keyDownMonitor: Any?
    private var keyUpMonitor: Any?
    
    private func setupKeyboardMonitoring() {
        // Monitor keyboard events at the application level
        // Consume arrow key and +/- events to prevent system beep sounds
        keyDownMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            Keyboard.setKeyPressed(event.keyCode, isOn: true)
            // Consume arrow keys and +/- to prevent system beep sound
            if event.keyCode == KeyCodes.upArrow.rawValue || event.keyCode == KeyCodes.downArrow.rawValue ||
               event.keyCode == KeyCodes.leftArrow.rawValue || event.keyCode == KeyCodes.rightArrow.rawValue ||
               event.keyCode == KeyCodes.equal.rawValue || event.keyCode == KeyCodes.minus.rawValue {
                return nil  // Consume the event to prevent system sound
            }
            return event
        }
        
        keyUpMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyUp) { [weak self] event in
            Keyboard.setKeyPressed(event.keyCode, isOn: false)
            // Consume arrow keys and +/- to prevent system beep sound
            if event.keyCode == KeyCodes.upArrow.rawValue || event.keyCode == KeyCodes.downArrow.rawValue ||
               event.keyCode == KeyCodes.leftArrow.rawValue || event.keyCode == KeyCodes.rightArrow.rawValue ||
               event.keyCode == KeyCodes.equal.rawValue || event.keyCode == KeyCodes.minus.rawValue {
                return nil  // Consume the event to prevent system sound
            }
            return event
        }
    }
    
    deinit {
        if let monitor = keyDownMonitor {
            NSEvent.removeMonitor(monitor)
        }
        if let monitor = keyUpMonitor {
            NSEvent.removeMonitor(monitor)
        }
    }
    #endif
    
    var drawableSizeWillChange: ((MTLDevice, CGSize, MTLStorageMode) -> Void) { { [weak self] device, size, gBufferStorageMode in
            self?.scene.camera.updateProjection(drawableSize: size)
        
            // Re-create GBuffer textures to match the new drawable size.
            self?.scene.gBufferTextures.makeTextures(device: device, size: size, storageMode: gBufferStorageMode)
        }
    }
    
    var useSinglePassDeferred: Bool {
        #if targetEnvironment(simulator)
        return false
        #else
        let device = MTLCreateSystemDefaultDevice()!
        return device.supportsFamily(.apple1)
        #endif
    }
}
