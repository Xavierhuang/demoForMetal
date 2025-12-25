// https://github.com/twohyjr/NSView-Keyboard-and-Mouse-Input/blob/master/ViewInputExtension.swift

import Cocoa
import simd
import MetalKit

//--- Keyboard Input ---
extension GameView { // <<<< -----------------Replace GameView with the view name you want keyboard input on
    override var acceptsFirstResponder: Bool { return true }
    
    override func keyDown(with event: NSEvent) {
        Keyboard.setKeyPressed(event.keyCode, isOn: true)
    }
    
    override func keyUp(with event: NSEvent) {
        Keyboard.setKeyPressed(event.keyCode, isOn: false)
    }
}

//--- Keyboard Input for MTKView (used by ViewController) ---
extension MTKView {
    #if os(macOS)
    public override var acceptsFirstResponder: Bool { 
        return true 
    }
    
    public override func becomeFirstResponder() -> Bool {
        let result = super.becomeFirstResponder()
        if result {
            print("MTKView becomeFirstResponder: SUCCESS")
        } else {
            print("MTKView becomeFirstResponder: FAILED")
        }
        return result
    }
    
    public override func keyDown(with event: NSEvent) {
        Keyboard.setKeyPressed(event.keyCode, isOn: true)
    }
    
    public override func keyUp(with event: NSEvent) {
        Keyboard.setKeyPressed(event.keyCode, isOn: false)
    }
    #endif
}

//--- Mouse Button Input ---
extension GameView {  // <<<< -----------------Replace GameView with the view name you want keyboard input on
    override func mouseDown(with event: NSEvent) {
        Mouse.setMouseButtonPressed(button: event.buttonNumber, isOn: true)
        Mouse.resetMouseDelta()
    }
    
    override func mouseUp(with event: NSEvent) {
        Mouse.setMouseButtonPressed(button: event.buttonNumber, isOn: false)
    }
    
    override func rightMouseDown(with event: NSEvent) {
        Mouse.setMouseButtonPressed(button: event.buttonNumber, isOn: true)
        Mouse.resetMouseDelta()
    }
    
    override func rightMouseUp(with event: NSEvent) {
        Mouse.setMouseButtonPressed(button: event.buttonNumber, isOn: false)
    }
    
    override func otherMouseDown(with event: NSEvent) {
        Mouse.setMouseButtonPressed(button: event.buttonNumber, isOn: true)
        Mouse.resetMouseDelta()
    }
    
    override func otherMouseUp(with event: NSEvent) {
        Mouse.setMouseButtonPressed(button: event.buttonNumber, isOn: false)
    }
    
}

//--- Mouse Button Input for MTKView (used by ViewController) ---
extension MTKView {
    public override func mouseDown(with event: NSEvent) {
        #if os(macOS)
        print("MTKView mouseDown: button=\(event.buttonNumber)")
        Mouse.setMouseButtonPressed(button: event.buttonNumber, isOn: true)
        Mouse.resetMouseDelta()
        // Set initial mouse position
        let locationInView = self.convert(event.locationInWindow, from: nil)
        let position = SIMD2<Float>(Float(locationInView.x), Float(locationInView.y))
        Mouse.setOverallMousePosition(position: position)
        #endif
    }
    
    public override func mouseUp(with event: NSEvent) {
        #if os(macOS)
        print("MTKView mouseUp: button=\(event.buttonNumber)")
        Mouse.setMouseButtonPressed(button: event.buttonNumber, isOn: false)
        #endif
    }
    
    public override func rightMouseDown(with event: NSEvent) {
        #if os(macOS)
        Mouse.setMouseButtonPressed(button: event.buttonNumber, isOn: true)
        Mouse.resetMouseDelta()
        #endif
    }
    
    public override func rightMouseUp(with event: NSEvent) {
        #if os(macOS)
        Mouse.setMouseButtonPressed(button: event.buttonNumber, isOn: false)
        #endif
    }
    
    public override func otherMouseDown(with event: NSEvent) {
        #if os(macOS)
        Mouse.setMouseButtonPressed(button: event.buttonNumber, isOn: true)
        Mouse.resetMouseDelta()
        #endif
    }
    
    public override func otherMouseUp(with event: NSEvent) {
        #if os(macOS)
        Mouse.setMouseButtonPressed(button: event.buttonNumber, isOn: false)
        #endif
    }
}

// --- Mouse Movement ---
extension GameView {  // <<<< -----------------Replace GameView with the view name you want keyboard input on
    override func mouseMoved(with event: NSEvent) {
        setMousePositionChanged(event: event)
    }
    
    override func scrollWheel(with event: NSEvent) {
        #if os(macOS)
        Mouse.scrollMouse(deltaY: Float(event.deltaY))
        #endif
    }
    
    override func mouseDragged(with event: NSEvent) {
        setMousePositionChanged(event: event)
    }
    
    override func rightMouseDragged(with event: NSEvent) {
        setMousePositionChanged(event: event)
    }
    
    override func otherMouseDragged(with event: NSEvent) {
        setMousePositionChanged(event: event)
        
    }
    
    private func setMousePositionChanged(event: NSEvent){
        #if os(macOS)
        let overallLocation = SIMD2<Float>(Float(event.locationInWindow.x),
                                           Float(event.locationInWindow.y))
        let deltaChange = SIMD2<Float>(Float(event.deltaX),
                                       Float(event.deltaY))
        Mouse.setMousePositionChange(overallPosition: overallLocation,
                                     deltaPosition: deltaChange)
        #endif
    }
    
    override func updateTrackingAreas() {
        let area = NSTrackingArea(rect: self.bounds,
                                  options: [NSTrackingArea.Options.activeAlways,
                                            NSTrackingArea.Options.mouseMoved,
                                            NSTrackingArea.Options.enabledDuringMouseDrag],
                                  owner: self,
                                  userInfo: nil)
        self.addTrackingArea(area)
    }
    
}

// --- Mouse Movement for MTKView (used by ViewController) ---
extension MTKView {
    // Don't track mouseMoved - only track during drag
    // public override func mouseMoved(with event: NSEvent) {
    //     // Only track when button is pressed
    // }
    
    public override func scrollWheel(with event: NSEvent) {
        #if os(macOS)
        Mouse.scrollMouse(deltaY: Float(event.deltaY))
        #endif
    }
    
    public override func mouseDragged(with event: NSEvent) {
        #if os(macOS)
        // Only update mouse position during drag (button is held down)
        setMousePositionChanged(event: event)
        let dx = Mouse.getDX()
        let dy = Mouse.getDY()
        if abs(dx) > 0.1 || abs(dy) > 0.1 {
            print("MTKView mouseDragged: dx=\(dx), dy=\(dy)")
        }
        #endif
    }
    
    public override func rightMouseDragged(with event: NSEvent) {
        #if os(macOS)
        setMousePositionChanged(event: event)
        #endif
    }
    
    public override func otherMouseDragged(with event: NSEvent) {
        #if os(macOS)
        setMousePositionChanged(event: event)
        #endif
    }
    
    private func setMousePositionChanged(event: NSEvent){
        #if os(macOS)
        // Convert to view coordinates (relative to this view, not window)
        let locationInView = self.convert(event.locationInWindow, from: nil)
        let overallLocation = SIMD2<Float>(Float(locationInView.x),
                                           Float(locationInView.y))
        // For mouse drag events, use the event's deltaX/deltaY if available
        // Otherwise Mouse class will calculate from position change
        let deltaChange = SIMD2<Float>(Float(event.deltaX),
                                       Float(event.deltaY))
        Mouse.setMousePositionChange(overallPosition: overallLocation,
                                     deltaPosition: deltaChange)
        #endif
    }
    
    public override func updateTrackingAreas() {
        super.updateTrackingAreas()
        #if os(macOS)
        let area = NSTrackingArea(rect: self.bounds,
                                  options: [NSTrackingArea.Options.activeAlways,
                                            NSTrackingArea.Options.mouseMoved,
                                            NSTrackingArea.Options.enabledDuringMouseDrag],
                                  owner: self,
                                  userInfo: nil)
        self.addTrackingArea(area)
        #endif
    }
}

