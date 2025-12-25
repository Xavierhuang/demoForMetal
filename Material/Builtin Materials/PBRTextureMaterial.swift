import MetalKit

class PBRTextureMaterial: Material {
    
    private var _textureReference: TextureReference!
    
    override init() {
        super.init()
        fragmentFunctionName = FragmentFunctionNames.PBRTexture
    }
    
    convenience init(_ textureReference: TextureReference) {
        self.init()
        _textureReference = textureReference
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
    
    override func setGpuValues() {
        super.setGpuValues()
        Graphics.renderCommandEncoder.setFragmentSamplerState(SamplerStateCache.get(.Linear), index: 0)
        Graphics.renderCommandEncoder.setFragmentTexture(TextureCache.get(_textureReference), index: 0)
    }
    
    // Convenience methods for common material types
    static func metallic(_ textureReference: TextureReference, roughness: Float = 0.2) -> PBRTextureMaterial {
        let material = PBRTextureMaterial(textureReference)
        material.setAlbedo(float3(1, 1, 1))  // White tint (texture provides color)
        material.setMetallic(1.0)
        material.setRoughness(roughness)
        return material
    }
    
    static func plastic(_ textureReference: TextureReference, roughness: Float = 0.3) -> PBRTextureMaterial {
        let material = PBRTextureMaterial(textureReference)
        material.setAlbedo(float3(1, 1, 1))  // White tint
        material.setMetallic(0.0)
        material.setRoughness(roughness)
        return material
    }
    
    static func painted(_ textureReference: TextureReference, roughness: Float = 0.4) -> PBRTextureMaterial {
        let material = PBRTextureMaterial(textureReference)
        material.setAlbedo(float3(1, 1, 1))
        material.setMetallic(0.0)
        material.setRoughness(roughness)
        return material
    }
}

