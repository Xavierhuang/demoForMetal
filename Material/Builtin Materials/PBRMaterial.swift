import MetalKit

class PBRMaterial: Material {
    
    override init() {
        super.init()
        fragmentFunctionName = FragmentFunctionNames.PBR
    }
    
    func setAlbedo(_ albedo: float3) {
        materialData.albedo = albedo
    }
    
    func setMetallic(_ metallic: Float) {
        materialData.metallic = max(0.0, min(1.0, metallic))
    }
    
    func setRoughness(_ roughness: Float) {
        materialData.roughness = max(0.0, min(1.0, roughness))
    }
    
    // Convenience methods for common materials
    static func gold() -> PBRMaterial {
        let material = PBRMaterial()
        material.setAlbedo(float3(0.8, 0.6, 0.2))  // Dark yellow/brown
        material.setMetallic(1.0)
        material.setRoughness(0.1)  // Very smooth
        return material
    }
    
    static func copper() -> PBRMaterial {
        let material = PBRMaterial()
        material.setAlbedo(float3(0.7, 0.4, 0.3))  // Dark orange/brown
        material.setMetallic(1.0)
        material.setRoughness(0.2)
        return material
    }
    
    static func chrome() -> PBRMaterial {
        let material = PBRMaterial()
        material.setAlbedo(float3(0.5, 0.5, 0.5))  // Gray
        material.setMetallic(1.0)
        material.setRoughness(0.05)  // Very smooth, mirror-like
        return material
    }
    
    static func plastic(_ color: float3) -> PBRMaterial {
        let material = PBRMaterial()
        material.setAlbedo(color)
        material.setMetallic(0.0)
        material.setRoughness(0.3)
        return material
    }
    
    static func wood() -> PBRMaterial {
        let material = PBRMaterial()
        material.setAlbedo(float3(0.4, 0.25, 0.15))  // Brown
        material.setMetallic(0.0)
        material.setRoughness(0.4)
        return material
    }
    
    static func concrete() -> PBRMaterial {
        let material = PBRMaterial()
        material.setAlbedo(float3(0.5, 0.5, 0.5))  // Gray
        material.setMetallic(0.0)
        material.setRoughness(0.9)  // Very rough
        return material
    }
    
    static func rubber(_ color: float3) -> PBRMaterial {
        let material = PBRMaterial()
        material.setAlbedo(color)
        material.setMetallic(0.0)
        material.setRoughness(0.8)  // Very rough
        return material
    }
    
    // Polished floor materials
    static func polishedFloor() -> PBRMaterial {
        let material = PBRMaterial()
        material.setAlbedo(float3(0.15, 0.18, 0.22))  // Dark blue-grey (darker, more blue)
        material.setMetallic(0.1)  // Slight metallic for reflections
        material.setRoughness(0.2)  // Smooth and reflective
        return material
    }
    
    static func polishedWoodFloor() -> PBRMaterial {
        let material = PBRMaterial()
        material.setAlbedo(float3(0.3, 0.2, 0.15))  // Rich brown wood
        material.setMetallic(0.0)
        material.setRoughness(0.15)  // Smooth polished wood
        return material
    }
    
    static func polishedStoneFloor() -> PBRMaterial {
        let material = PBRMaterial()
        material.setAlbedo(float3(0.4, 0.35, 0.3))  // Warm stone/beige
        material.setMetallic(0.0)
        material.setRoughness(0.1)  // Very smooth
        return material
    }
    
    static func marble() -> PBRMaterial {
        let material = PBRMaterial()
        material.setAlbedo(float3(0.9, 0.9, 0.85))  // Off-white
        material.setMetallic(0.0)
        material.setRoughness(0.1)  // Very smooth, polished
        return material
    }
    
    static func darkWood() -> PBRMaterial {
        let material = PBRMaterial()
        material.setAlbedo(float3(0.2, 0.15, 0.1))  // Dark brown
        material.setMetallic(0.0)
        material.setRoughness(0.3)  // Smooth wood finish
        return material
    }
    
    static func grass() -> PBRMaterial {
        let material = PBRMaterial()
        material.setAlbedo(float3(0.2, 0.4, 0.15))  // Green grass color
        material.setMetallic(0.0)
        material.setRoughness(0.7)  // Rough like grass
        return material
    }
    
    static func brightGrass() -> PBRMaterial {
        let material = PBRMaterial()
        material.setAlbedo(float3(0.25, 0.5, 0.2))  // Brighter, more vibrant green
        material.setMetallic(0.0)
        material.setRoughness(0.6)  // Slightly smoother
        return material
    }
}

