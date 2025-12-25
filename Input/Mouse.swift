// https://github.com/twohyjr/NSView-Keyboard-and-Mouse-Input/blob/master/Mouse.swift

#if os(macOS)
import Cocoa
import simd

enum MouseCodes: Int {
    case left = 0
    case right = 1
    case center = 2
}

class Mouse {
    private static var _MOUSE_BUTTON_COUNT = 12
    private static var _mouseButtonList = [Bool].init(repeating: false, count: _MOUSE_BUTTON_COUNT)
    
    private static var _overallMousePosition = SIMD2<Float>(0, 0)
    private static var _mousePositionDelta = SIMD2<Float>(0, 0)
    private static var _lastMousePosition = SIMD2<Float>(0, 0)
    
    private static var _scrollWheelPosition: Float = 0
    private static var _lastWheelPosition: Float = 0.0
    private static var _scrollWheelChange: Float = 0.0
    
    public static var overrallPosX: Float {
        return _overallMousePosition.x
    }
    
    public static var overrallPosY: Float {
        return _overallMousePosition.y
    }
    
    public static func setMouseButtonPressed(button: Int, isOn: Bool){
        _mouseButtonList[button] = isOn
        if isOn {
            // When button is pressed, initialize last position to current position
            _lastMousePosition = _overallMousePosition
        }
    }
    
    public static func isMouseButtonPressed(button: MouseCodes)->Bool{
        return _mouseButtonList[Int(button.rawValue)] == true
    }
    
    public static func setOverallMousePosition(position: SIMD2<Float>){
        self._overallMousePosition = position
    }
    
    public static func resetMouseDelta(){
        self._mousePositionDelta = SIMD2<Float>(0, 0)
        self._lastMousePosition = self._overallMousePosition
    }
    
    ///Sets the delta distance the mouse had moved
    public static func setMousePositionChange(overallPosition: SIMD2<Float>, deltaPosition: SIMD2<Float>){
        // Calculate delta from position change
        let positionDelta = overallPosition - _lastMousePosition
        self._overallMousePosition = overallPosition
        // Use the provided deltaPosition if available, otherwise use calculated position delta
        if abs(deltaPosition.x) > 0.001 || abs(deltaPosition.y) > 0.001 {
            self._mousePositionDelta += deltaPosition
        } else {
            self._mousePositionDelta += positionDelta
        }
        self._lastMousePosition = overallPosition
    }
    
    public static func scrollMouse(deltaY: Float){
        _scrollWheelPosition += deltaY
        _scrollWheelChange += deltaY
    }
    
    //Returns the overall position of the mouse on the current window
    public static func getMouseWindowPosition()->SIMD2<Float>{
        return _overallMousePosition
    }
    
    ///Returns the movement of the wheel since last time getDWheel() was called
    public static func getDWheel()->Float{
        let position = _scrollWheelChange
        _scrollWheelChange = 0
        return position
    }
    
    ///Movement on the y axis since last time getDY() was called.
    public static func getDY()->Float{
        let result = _mousePositionDelta.y
        _mousePositionDelta.y = 0
        return result
    }
    
    ///Movement on the x axis since last time getDX() was called.
    public static func getDX()->Float{
        let result = _mousePositionDelta.x
        _mousePositionDelta.x = 0
        return result
    }
    
    //Returns the mouse position in screen-view coordinates [-1, 1]
    // Note: This requires screen size to be passed in, as GameViewRenderer is not available in this context
    public static func getMouseViewportPosition(screenSize: SIMD2<Float>)->SIMD2<Float>{
        let x = (_overallMousePosition.x - screenSize.x * 0.5) / (screenSize.x * 0.5)
        let y = (_overallMousePosition.y - screenSize.y * 0.5) / (screenSize.y * 0.5)
        return SIMD2<Float>(x, y)
    }
}
#endif // os(macOS)
