/*
See the LICENSE.txt file for this sample’s licensing information.

Abstract:
A struct that represents a material used by a SubMesh.
*/

import MetalKit

struct Material {
    
    var baseColor: MTLTexture
    var normal: MTLTexture
    var specular: MTLTexture
    
    init(_ mdlMaterial: MDLMaterial, textureLoader: MTKTextureLoader, device: MTLDevice, modelURL: URL? = nil) {
        
        baseColor = Material.makeTexture(from: mdlMaterial,
                                         materialSemantic: .baseColor,
                                         textureLoader: textureLoader,
                                         device: device,
                                         modelURL: modelURL)
        
        normal = Material.makeTexture(from: mdlMaterial,
                                      materialSemantic: .tangentSpaceNormal,
                                      textureLoader: textureLoader,
                                      device: device,
                                      modelURL: modelURL)
        
        specular = Material.makeTexture(from: mdlMaterial,
                                        materialSemantic: .specular,
                                        textureLoader: textureLoader,
                                        device: device,
                                        modelURL: modelURL)
    }
    
    static private func makeTexture(from material: MDLMaterial,
                                    materialSemantic: MDLMaterialSemantic,
                                    textureLoader: MTKTextureLoader,
                                    device: MTLDevice,
                                    modelURL: URL? = nil) -> MTLTexture {
        
        var newTexture: MTLTexture?
        // MTKTextureLoader automatically handles sRGB color space for images with sRGB profiles
        let textureLoaderOptions: [MTKTextureLoader.Option: Any] = [
            .textureUsage: MTLTextureUsage.shaderRead.rawValue,
            .textureStorageMode: MTLStorageMode.private.rawValue]
        
        let properties = material.properties(with: materialSemantic)
        let hasProperties = !properties.isEmpty
        
        // If no properties found and this is a Samus model, try to load textures manually
        if !hasProperties, let modelURL = modelURL, modelURL.lastPathComponent.contains("samus") {
            print("Samus model has no material properties for \(materialSemantic), trying manual texture load...")
            let modelDirectory = modelURL.deletingLastPathComponent()
            let possibleNames: [String]
            switch materialSemantic {
            case .baseColor:
                possibleNames = ["samus 2.png", "samus.png"]
            case .tangentSpaceNormal:
                possibleNames = ["samus_N 2.png", "samus_N.png"]
            case .specular:
                possibleNames = ["samus 2.png", "samus.png"]
            default:
                possibleNames = []
            }
            
            for textureName in possibleNames {
                // Try loading from model directory first
                let textureURL = modelDirectory.appendingPathComponent(textureName)
                if FileManager.default.fileExists(atPath: textureURL.path) {
                    if let texture = try? textureLoader.newTexture(URL: textureURL, options: textureLoaderOptions) {
                        print("  ✓ Manually loaded Samus texture from directory: \(textureName)")
                        newTexture = texture
                        break
                    }
                }
                
                // Try loading from bundle as fallback
                let resourceName = (textureName as NSString).deletingPathExtension
                let resourceExtension = (textureName as NSString).pathExtension.isEmpty ? "png" : (textureName as NSString).pathExtension
                if let bundleURL = Bundle.main.url(forResource: resourceName, withExtension: resourceExtension) {
                    if let texture = try? textureLoader.newTexture(URL: bundleURL, options: textureLoaderOptions) {
                        print("  ✓ Manually loaded Samus texture from bundle: \(textureName)")
                        newTexture = texture
                        break
                    }
                }
            }
            
            if newTexture == nil {
                print("  ✗ Failed to manually load any Samus texture for \(materialSemantic)")
            }
        }
        
        // Try loading from material properties if they exist
        for property in properties {
            // Load the textures with shader read using private storage
            // MTKTextureLoader automatically handles sRGB color space for images with sRGB profiles
            let propertyTextureLoaderOptions: [MTKTextureLoader.Option: Any] = [
            .textureUsage: MTLTextureUsage.shaderRead.rawValue,
            .textureStorageMode: MTLStorageMode.private.rawValue]
            
            switch property.type {
            case .string:
                if let stringValue = property.stringValue {
                    print("Trying to load texture: '\(stringValue)' for semantic: \(materialSemantic)")
                    
                    // Try multiple methods to find the texture
                    
                    // 1. Try as asset catalog name
                    if let texture = try? textureLoader.newTexture(name: stringValue, scaleFactor: 1.0, bundle: nil, options: propertyTextureLoaderOptions) {
                        print("  ✓ Found in asset catalog")
                        newTexture = texture
                        break
                    }
                    
                    // 2. Try loading from bundle by resource name (removing extension if present)
                    let resourceName = (stringValue as NSString).deletingPathExtension
                    let resourceExtension = (stringValue as NSString).pathExtension.isEmpty ? "png" : (stringValue as NSString).pathExtension
                    
                    if let bundleURL = Bundle.main.url(forResource: resourceName, withExtension: resourceExtension) {
                        if let texture = try? textureLoader.newTexture(URL: bundleURL, options: propertyTextureLoaderOptions) {
                            print("  ✓ Found in bundle: \(bundleURL.lastPathComponent)")
                            newTexture = texture
                            break
                        }
                    }
                    
                    // 3. Try loading from same directory as model file
                    if let modelURL = modelURL {
                        let modelDirectory = modelURL.deletingLastPathComponent()
                        let textureURL = modelDirectory.appendingPathComponent(stringValue)
                        if FileManager.default.fileExists(atPath: textureURL.path) {
                            if let texture = try? textureLoader.newTexture(URL: textureURL, options: propertyTextureLoaderOptions) {
                                print("  ✓ Found in model directory: \(textureURL.lastPathComponent)")
                                newTexture = texture
                                break
                            }
                        }
                    }
                    
                    print("  ✗ Texture not found, will use default")
                }
            case .URL:
                if let textureURL = property.urlValue {
                    // Attempt to load the texture from the file system
                    if let texture = try? textureLoader.newTexture(URL: textureURL, options: propertyTextureLoaderOptions) {
                        newTexture = texture
                        break
                    }
                    
                    // If absolute URL fails, try relative to model directory
                    if let modelURL = modelURL, !textureURL.isFileURL {
                        let modelDirectory = modelURL.deletingLastPathComponent()
                        let relativeTextureURL = modelDirectory.appendingPathComponent(textureURL.lastPathComponent)
                        if FileManager.default.fileExists(atPath: relativeTextureURL.path) {
                            if let texture = try? textureLoader.newTexture(URL: relativeTextureURL, options: propertyTextureLoaderOptions) {
                                newTexture = texture
                                break
                            }
                        }
                    }
                }
            default:
                // Skip unsupported property types
                continue
            }
        }
        
        // If no texture was found and this is a Samus model, try manual texture loading as fallback
        if newTexture == nil, let modelURL = modelURL, modelURL.lastPathComponent.contains("samus") {
            print("Samus model texture not loaded from properties for \(materialSemantic), trying manual texture load...")
            let modelDirectory = modelURL.deletingLastPathComponent()
            let possibleNames: [String]
            switch materialSemantic {
            case .baseColor:
                possibleNames = ["samus 2.png", "samus.png"]
            case .tangentSpaceNormal:
                possibleNames = ["samus_N 2.png", "samus_N.png"]
            case .specular:
                possibleNames = ["samus 2.png", "samus.png"]
            default:
                possibleNames = []
            }
            
            for textureName in possibleNames {
                // Try loading from model directory first
                let textureURL = modelDirectory.appendingPathComponent(textureName)
                if FileManager.default.fileExists(atPath: textureURL.path) {
                    if let texture = try? textureLoader.newTexture(URL: textureURL, options: textureLoaderOptions) {
                        print("  ✓ Manually loaded Samus texture from directory: \(textureName)")
                        newTexture = texture
                        break
                    }
                }
                
                // Try loading from bundle as fallback
                let resourceName = (textureName as NSString).deletingPathExtension
                let resourceExtension = (textureName as NSString).pathExtension.isEmpty ? "png" : (textureName as NSString).pathExtension
                if let bundleURL = Bundle.main.url(forResource: resourceName, withExtension: resourceExtension) {
                    if let texture = try? textureLoader.newTexture(URL: bundleURL, options: textureLoaderOptions) {
                        print("  ✓ Manually loaded Samus texture from bundle: \(textureName)")
                        newTexture = texture
                        break
                    }
                }
            }
            
            if newTexture == nil {
                print("  ✗ Failed to manually load any Samus texture for \(materialSemantic)")
            }
        }
        
        // If no texture was found, create a default texture
        if newTexture == nil {
            newTexture = Material.createDefaultTexture(for: materialSemantic, device: device)
        }
        
        return newTexture!
    }
    
    static private func createDefaultTexture(for semantic: MDLMaterialSemantic,
                                            device: MTLDevice) -> MTLTexture {
        
        // Set default pixel data based on semantic
        var pixelData: [UInt8]
        switch semantic {
        case .baseColor:
            // White color (1, 1, 1, 1)
            pixelData = [255, 255, 255, 255]
        case .tangentSpaceNormal:
            // Flat normal pointing up (0.5, 0.5, 1.0) in tangent space, encoded as (128, 128, 255, 255)
            pixelData = [128, 128, 255, 255]
        case .specular:
            // No specular (0, 0, 0, 1)
            pixelData = [0, 0, 0, 255]
        default:
            // Default to white
            pixelData = [255, 255, 255, 255]
        }
        
        // Create a 1x1 texture with shared storage mode (allows CPU writes)
        // For small default textures, shared mode is fine
        let textureDescriptor = MTLTextureDescriptor.texture2DDescriptor(
            pixelFormat: .rgba8Unorm,
            width: 1,
            height: 1,
            mipmapped: false
        )
        textureDescriptor.usage = .shaderRead
        textureDescriptor.storageMode = .shared  // Use shared mode so we can write directly
        
        guard let texture = device.makeTexture(descriptor: textureDescriptor) else {
            fatalError("Failed to create default texture")
        }
        
        // Write pixel data directly (this works with shared storage mode)
        let region = MTLRegion(origin: MTLOrigin(x: 0, y: 0, z: 0),
                              size: MTLSize(width: 1, height: 1, depth: 1))
        texture.replace(region: region, mipmapLevel: 0, withBytes: pixelData, bytesPerRow: 4)
        
        return texture
    }
}
