import MetalKit

enum SceneType {
    case Sandbox
//    case Lighting
//    case ObjLoading
    case MonaLisa
    case UVsGradient
    case CubeAndQuad
    case PointingTriangles
    case PBRShowcase
    case SamusPBR
    case SamusArmy
}

class SceneManager {
    
    private static var _currentScene: Scene!
    
    public static func initialize(_ sceneType: SceneType){
        setScene(sceneType)
    }
    
    public static func setScene(_ sceneType: SceneType){
        switch sceneType {
        case .Sandbox:
            _currentScene = SandboxScene()
        case .MonaLisa:
            _currentScene = MonaLisaScene()
        case .UVsGradient:
            _currentScene = UVsGradientScene()
        case .CubeAndQuad:
            _currentScene = CubeAndQuadScene()
        case .PointingTriangles:
            _currentScene = PointingTrianglesScene()
        case .PBRShowcase:
            _currentScene = PBRShowcaseScene()
        case .SamusPBR:
            _currentScene = SamusPBRScene()
        case .SamusArmy:
            _currentScene = SamusArmyScene()
        }
    }
    
    public static func tickScene() {
        
        _currentScene.earlyUpdate()
        _currentScene.update()
        _currentScene.lateUpdate()
        
        _currentScene.render()
    }
}
