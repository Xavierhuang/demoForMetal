/*
See the LICENSE.txt file for this sample’s licensing information.

Abstract:
A container for all of the resources (textures, buffers, and meshes) that the renderer uses.
*/

import MetalKit
#if os(macOS)
import QuartzCore
#endif

// The max number of command buffers in flight
let maxFramesInFlight = 3

// MARK: - Scene
class Scene {
    
    var camera = Camera(nearPlane: 1, farPlane: 150, fieldOfView: 65)
    
    // Current frame number
    var frameNumber: Int = 0
    
    // Frame time tracking for FPS calculation
    private var lastFrameTime: CFTimeInterval = 0
    
    // The total number of lights
    let numberOfLights = 2000
    
    // 30% of lights are around the tree
    let treeLights: Int
    
    // 40% of lights are on the ground inside the columns
    let groundLights: Int
    
    // 30% of lights are around the outside of the columns
    let columnLights: Int
    
    // Number of vertices in our 2D fairy model
    let fairyVerticesCount = 7
    
    // The projection matrix for the shadow map pass
    let shadowProjectionMatrix = Transform.orthographicProjection(-53, 53, -33, 53, -53, 53)
    
    // Current buffer index to fill with dynamic uniform data and set for the current frame
    var currentBufferIndex: Int = 0
    
    // The textures that make up the "geometry buffer".
    var gBufferTextures = GBufferTextures()
    
    // Depth texture used to render shadows
    let shadowMap: MTLTexture
    
    // Buffers used to store dynamically changing per frame data
    private var frameDataBuffers = [BufferView<AAPLFrameData>]()
    
    // Returns the frameData buffer for the current frame.
    var frameData: BufferView<AAPLFrameData> {
        frameDataBuffers[currentBufferIndex]
    }
    
    // Buffers used to story dynamically changing light positions
    private var lightPositionsBuffers = [BufferView<SIMD4<Float>>]()
    
    var lightPositions: BufferView<SIMD4<Float>> {
        lightPositionsBuffers[currentBufferIndex]
    }
    
    // Light positions before transformation to positions in current frame
    private var originalLightPositions = [SIMD4<Float>]()
    
    // Buffer for constant light data
    let pointLights: BufferView<AAPLPointLight>
    
    // Mesh for an icosahedron used for rendering point lights
    let icosahedron: Mesh
    
    // Array of meshes loaded from the model file
    var meshes = [Mesh]()
    
    // Array of Samus meshes
    var samusMeshes = [Mesh]()
    
    // Samus scale (adjustable with arrow keys)
    var samusScale: Float = 5.0
    
    // Camera controls (macOS only)
    #if os(macOS)
    var cameraDistance: Float = 35.0  // Closer for better view
    var cameraRotationY: Float = .pi  // Face forward (180 degrees)
    var cameraRotationX: Float = 0.35   // Slightly elevated
    var targetPosition = SIMD3<Float>(0, 3, 0)  // Focus on Samus area
    #endif
    
    // Performance metrics
    private var frameTimeHistory: [Float] = []
    private let maxFrameTimeHistory = 60
    var averageFPS: Float {
        guard !frameTimeHistory.isEmpty else { return 0 }
        let avgFrameTime = frameTimeHistory.reduce(0, +) / Float(frameTimeHistory.count)
        return 1.0 / avgFrameTime
    }
    
    // Mesh buffer for simple Quad
    let quadVertexBuffer: BufferView<AAPLSimpleVertex>
    
    // Mesh for sphere use to render the skybox
    var skyMesh: Mesh!
    
    // Texture for skybox
    var skyMap: MTLTexture!
    
    // Mesh buffer for fairies
    var fairy: BufferView<AAPLSimpleVertex>!
    
    // Texture to create smooth round particles
    var fairyMap: MTLTexture!
    
    // Vertex descriptor for models loaded with MetalKit
    let defaultVertexDescriptor: MTLVertexDescriptor = {
        let descriptor = MTLVertexDescriptor()
        // Positions.
        let position = descriptor.attributes[AAPLVertexAttributePosition.rawValue]
        position.format = .float3
        position.bufferIndex = Int(AAPLBufferIndexMeshPositions.rawValue)
        
        // Texture coordinates.
        let texcoord = descriptor.attributes[AAPLVertexAttributeTexcoord.rawValue]
        texcoord.format = .float2
        texcoord.bufferIndex = Int(AAPLBufferIndexMeshGenerics.rawValue)
        
        // Normals.
        let normals = descriptor.attributes[AAPLVertexAttributeNormal.rawValue]
        normals.format = .half4
        normals.offset = 8
        normals.bufferIndex = Int(AAPLBufferIndexMeshGenerics.rawValue)
        
        // Tangents.
        let tangents = descriptor.attributes[AAPLVertexAttributeTangent.rawValue]
        tangents.format = .half4
        tangents.offset = 16
        tangents.bufferIndex = Int(AAPLBufferIndexMeshGenerics.rawValue)
        
        // Bitangents.
        let bitangents = descriptor.attributes[AAPLVertexAttributeBitangent.rawValue]
        bitangents.format = .half4
        bitangents.offset = 24
        bitangents.bufferIndex = Int(AAPLBufferIndexMeshGenerics.rawValue)
        
        // Position Buffer Layout.
        descriptor.layouts[AAPLBufferIndexMeshPositions.rawValue].stride = 12
        
        // Generic Attribute Buffer Layout.
        descriptor.layouts[AAPLBufferIndexMeshGenerics.rawValue].stride = 32
        
        return descriptor
    }()
    
    // Vertex descriptor for models loaded with MetalKit
    let skyVertexDescriptor: MTLVertexDescriptor = {
        let descriptor = MTLVertexDescriptor()
        
        let position = descriptor.attributes[AAPLVertexAttributePosition.rawValue]
        position.format = .float3
        position.offset = 0
        position.bufferIndex = Int(AAPLBufferIndexMeshPositions.rawValue)
        
        descriptor.layouts[AAPLBufferIndexMeshPositions.rawValue].stride = 12
        
        let normals = descriptor.attributes[AAPLVertexAttributeNormal.rawValue]
        normals.format = .float3
        normals.offset = 0
        normals.bufferIndex = Int(AAPLBufferIndexMeshGenerics.rawValue)
        
        descriptor.layouts[AAPLBufferIndexMeshGenerics.rawValue].stride = 12
        return descriptor
    }()
    
    init(device: MTLDevice) {
        
        treeLights = Int(0.30 * Float(numberOfLights))
        groundLights = Int(Float(treeLights) + 0.40 * Float(numberOfLights))
        columnLights = Int(Float(groundLights) + 0.30 * Float(numberOfLights))
        
        // Create shadow map texture.
        let shadowTextureDescriptor = MTLTextureDescriptor
            .texture2DDescriptor(pixelFormat: .depth32Float,
                                 width: 2048,
                                 height: 2048,
                                 mipmapped: false)
        shadowTextureDescriptor.resourceOptions = .storageModePrivate
        shadowTextureDescriptor.usage = [.renderTarget, .shaderRead]
        
        guard let shadowMap = device.makeTexture(descriptor: shadowTextureDescriptor) else {
            fatalError("Failed to make shadowMap with: \(shadowTextureDescriptor.description)")
        }
        shadowMap.label = "Shadow Map"
        
        self.shadowMap = shadowMap
        
        // Create quad for fullscreen composition drawing
        let quadVertices: [AAPLSimpleVertex] = [
            AAPLSimpleVertex(position: vector_float2(x: -1, y: -1)),
            AAPLSimpleVertex(position: vector_float2(x: -1, y: 1)),
            AAPLSimpleVertex(position: vector_float2(x: 1, y: -1)),

            AAPLSimpleVertex(position: vector_float2(x: 1, y: -1)),
            AAPLSimpleVertex(position: vector_float2(x: -1, y: 1)),
            AAPLSimpleVertex(position: vector_float2(x: 1, y: 1))
        ]
        
        quadVertexBuffer = BufferView<AAPLSimpleVertex>(device: device,
                                                        array: quadVertices)

        pointLights = BufferView<AAPLPointLight>(device: device,
                                                 count: numberOfLights,
                                                 label: "LightData",
                                                 options: .storageModeShared)
        
        let storageMode = MTLResourceOptions.storageModeShared
        for index in 0..<maxFramesInFlight {
            let frameDataBuffer = BufferView<AAPLFrameData>(device: device,
                                                     count: 1,
                                                     label: "FrameData \(index)",
                                                     options: storageMode)
            frameDataBuffers.append(frameDataBuffer)
            
            let lightPositionsBuffer = BufferView<SIMD4<Float>>(device: device,
                                                            count: numberOfLights,
                                                            label: "LightPositions \(index)",
                                                            options: storageMode)
            lightPositionsBuffers.append(lightPositionsBuffer)
        }
        
        // Create a ModelIO vertexDescriptor so that the format/layout of the ModelIO mesh vertices
        //   cah be made to match Metal render pipeline's vertex descriptor layout
        let modelIOVertexDescriptor = MTKModelIOVertexDescriptorFromMetal(defaultVertexDescriptor)
        
        // Indicate how each Metal vertex descriptor attribute maps to each ModelIO  attribute
        modelIOVertexDescriptor.attribute(AAPLVertexAttributePosition.rawValue).name = MDLVertexAttributePosition
        modelIOVertexDescriptor.attribute(AAPLVertexAttributeTexcoord.rawValue).name = MDLVertexAttributeTextureCoordinate
        modelIOVertexDescriptor.attribute(AAPLVertexAttributeNormal.rawValue).name = MDLVertexAttributeNormal
        modelIOVertexDescriptor.attribute(AAPLVertexAttributeTangent.rawValue).name = MDLVertexAttributeTangent
        modelIOVertexDescriptor.attribute(AAPLVertexAttributeBitangent.rawValue).name = MDLVertexAttributeBitangent
        
        guard let modelFileURL = Bundle.main.url(forResource: "Temple", withExtension: "obj") else {
            fatalError("Assets/Meshes/Temple.obj not found in Main Bundle.")
        }
        
        meshes = Mesh.loadMeshes(url: modelFileURL, vertexDescriptor: modelIOVertexDescriptor, device: device)
        
        // Load Samus model
        guard let samusFileURL = Bundle.main.url(forResource: "samus 2", withExtension: "obj") else {
            fatalError("Assets/Meshes/samus 2.obj not found in Main Bundle.")
        }
        
        samusMeshes = Mesh.loadMeshes(url: samusFileURL, vertexDescriptor: modelIOVertexDescriptor, device: device)
        print("Loaded \(samusMeshes.count) Samus mesh(es)")
        
        // Create an icosahedron mesh for fairy light volumes
        do {
            let bufferAllocator = MTKMeshBufferAllocator(device: device)
            
            let unitInscribe = sqrtf(3.0) / 12.0 * (3.0 + sqrtf(5.0))
            
            let icosahedronMDLMesh = MDLMesh.newIcosahedron(withRadius: 1 / unitInscribe, inwardNormals: false, allocator: bufferAllocator)
            
            let icosahedronDescriptor = MDLVertexDescriptor()
            
            let positionAttribute = icosahedronDescriptor.attribute(AAPLVertexAttributePosition.rawValue)
            positionAttribute.name = MDLVertexAttributePosition
            positionAttribute.format = .float4
            positionAttribute.offset = 0
            positionAttribute.bufferIndex = Int(AAPLBufferIndexMeshPositions.rawValue)
            
            icosahedronDescriptor.layout(AAPLVertexAttributePosition.rawValue).stride = MemoryLayout<SIMD4<Float>>.stride
            
            icosahedronMDLMesh.vertexDescriptor = icosahedronDescriptor
            
            do {
                let mtkMesh = try MTKMesh(mesh: icosahedronMDLMesh, device: device)
                icosahedron = Mesh(metalKitMesh: mtkMesh)
            } catch {
                fatalError("Failed to create MTKMesh: \(error.localizedDescription)")
            }
        }
        
        let bufferAllocator = MTKMeshBufferAllocator(device: device)
        
        let sphereMDLMesh = MDLMesh.newEllipsoid(withRadii: SIMD3<Float>(repeating: 150),
                                                 radialSegments: 20,
                                                 verticalSegments: 20,
                                                 geometryType: .triangles,
                                                 inwardNormals: false,
                                                 hemisphere: false,
                                                 allocator: bufferAllocator)
        
        let sphereDescriptor = MTKModelIOVertexDescriptorFromMetal(skyVertexDescriptor)
        sphereDescriptor.attribute(AAPLVertexAttributePosition.rawValue).name = MDLVertexAttributePosition
        sphereDescriptor.attribute(AAPLVertexAttributeNormal.rawValue).name = MDLVertexAttributeNormal
        
        // Set the vertex descriptor to relayout vertices
        sphereMDLMesh.vertexDescriptor = sphereDescriptor
        
        do {
            let metalKitMesh = try MTKMesh(mesh: sphereMDLMesh, device: device)
            skyMesh = Mesh(metalKitMesh: metalKitMesh)
        } catch {
            fatalError("Failed to create MTKMesh: \(error.localizedDescription)")
        }
        
        let textureLoader = MTKTextureLoader(device: device)
        
        let textureLoaderOptions: [MTKTextureLoader.Option: Any] = [.textureUsage: MTLTextureUsage.shaderRead.rawValue,
                                                                    .textureStorageMode: MTLStorageMode.private.rawValue]
        
        do {
            let skyMap = try textureLoader.newTexture(name: "SkyMap",
                                              scaleFactor: 1.0,
                                              bundle: nil,
                                              options: textureLoaderOptions)
            skyMap.label = "Sky Map"
            
            self.skyMap = skyMap
        } catch {
            fatalError("Failed to create texture: \(error.localizedDescription)")
        }
        
        // Create a simple 2D triangle strip circle mesh for fairies
        var fairyVertices = [AAPLSimpleVertex]()
        let angle = 2 * .pi / Float(fairyVerticesCount)
        for index in 0..<fairyVerticesCount {
            let point = Float((index % 2) == 1 ? (index + 1) / 2 : -index / 2)
            let position = SIMD2<Float>(sinf(point * angle), cosf(point * angle))
            fairyVertices.append(AAPLSimpleVertex(position: position))
        }
        
        fairy = BufferView<AAPLSimpleVertex>(device: device,
                                             array: fairyVertices)

        do {
            fairyMap = try textureLoader.newTexture(name: "FairyMap",
                                                    scaleFactor: 1.0,
                                                    bundle: nil,
                                                    options: textureLoaderOptions)
            
        } catch {
            fatalError("Failed to create texture: \(error.localizedDescription)")
        }
                
        populateLights()
    }
    
    /// Creates lights and assigns each a different position, speed, and color.
    func populateLights() {
                
        for index in 0..<numberOfLights {
            let (position, speed) = createLightPositionAndSpeed(index)
            originalLightPositions.append(position)
            
            var pointLight = AAPLPointLight()
            pointLight.light_radius = .random(in: 25...35) / 10.0
            pointLight.light_speed = speed
            pointLight.light_color = createLightColor()
            pointLights.assign(pointLight, at: index)
        }
    }

    func createLightPositionAndSpeed(_ index: Int) -> (SIMD4<Float>, Float) {
        var distance: Float = 0
        var height: Float = 0
        var angle: Float = 0
        var speed: Float = 0

        if index < treeLights {
            distance = .random(in: 38...42)
            height = .random(in: 0...1)
            angle = .random(in: 0...(2 * .pi))
            speed = .random(in: 0.003...0.014)
        } else if index < groundLights {
            distance = .random(in: 140...260)
            height = .random(in: 140...150)
            angle = .random(in: 0...(2 * .pi))
            speed = .random(in: 0.006...0.027)
            speed *= .randomSign
        } else if index < columnLights {
            distance = .random(in: 365...380)
            height = .random(in: 150...190)
            angle = .random(in: 0...2 * .pi)
            speed = .random(in: 0.004...0.014)
            speed *= .randomSign
        }

        speed *= 0.5

        let position = SIMD4<Float>(distance * sinf(angle),
                                    height,
                                    distance * cosf(angle),
                                    1)
        return (position, speed)
    }

    func createLightColor() -> vector_float3 {
        let colorId = .random(in: 0...Int.max) % 3
        if colorId == 0 {
            return vector_float3(x: .random(in: 4...6),
                                 y: .random(in: 0...4),
                                 z: .random(in: 0...4))
        } else if colorId == 1 {
            return vector_float3(x: .random(in: 0...4),
                                 y: .random(in: 4...6),
                                 z: .random(in: 0...4))
        } else {
            return vector_float3(x: .random(in: 0...4),
                                 y: .random(in: 0...4),
                                 z: .random(in: 4...6))
        }
    }

    /// Update light positions for the current frame.
    func updateLights(frameNumber: Int, modelViewMatrix: simd_float4x4) {
                
        for lightIndex in 0..<numberOfLights {
            var currentPosition = SIMD4<Float>.zero
            let pointLight: AAPLPointLight = pointLights[lightIndex]

            if lightIndex < treeLights {
                
                var lightPeriod = Double(pointLight.light_speed * Float(frameNumber))
                
                lightPeriod += Double(originalLightPositions[lightIndex].y)
                lightPeriod -= floor(lightPeriod)
                
                // Use pow to slowly move the light outward as it reaches the branches of the tree
                let r = 1.2 + 10.0 * powf(Float(lightPeriod), 5.0)
                
                currentPosition.x = originalLightPositions[lightIndex].x * r
                currentPosition.y = 200.0 + Float(lightPeriod) * 400.0
                currentPosition.z = originalLightPositions[lightIndex].z * r
                currentPosition.w = 1
            } else {
                let rotationRadians = pointLight.light_speed * Float(frameNumber)
                let rotation = Transform.rotationMatrix(radians: rotationRadians, axis: .init(x: 0, y: 1, z: 0))
                currentPosition = rotation * originalLightPositions[lightIndex]
            }
            
            currentPosition = modelViewMatrix * currentPosition
            
            lightPositionsBuffers[currentBufferIndex].assign(currentPosition, at: lightIndex)
        }
    }
    
    /// Update resources for the current frame.
    func update() {
        
        // Increment the frameNumber
        frameNumber += 1
        
        var frameData = AAPLFrameData()
        
        // Set projection matrix and calculate inverted projection matrix
        frameData.projection_matrix = camera.projectionMatrix
        frameData.projection_matrix_inverse = camera.projectionMatrix.inverse
        
        // Set screen dimensions
        frameData.framebuffer_width = gBufferTextures.width
        frameData.framebuffer_height = gBufferTextures.height
        
        frameData.shininess_factor = 1
        frameData.fairy_specular_intensity = 32
        
        // Update performance metrics
        // Calculate frame time using system time
        let currentTime = CACurrentMediaTime()
        let currentFrameTime: Float
        if lastFrameTime > 0 {
            currentFrameTime = Float(currentTime - lastFrameTime)
        } else {
            currentFrameTime = 1.0 / 60.0  // Default 60fps for first frame
        }
        lastFrameTime = currentTime
        frameTimeHistory.append(currentFrameTime)
        if frameTimeHistory.count > maxFrameTimeHistory {
            frameTimeHistory.removeFirst()
        }
        
        // Camera controls (macOS only)
        #if os(macOS)
        // Mouse drag to rotate camera - only when left button is pressed
        if Mouse.isMouseButtonPressed(button: .left) {
            let mouseDX = Mouse.getDX()
            let mouseDY = Mouse.getDY()
            // Only update if there's actual movement
            if abs(mouseDX) > 0.001 || abs(mouseDY) > 0.001 {
                cameraRotationY += Float(mouseDX) * 0.005
                cameraRotationX = max(-Float.pi/2 + 0.1, min(Float.pi/2 - 0.1, cameraRotationX - Float(mouseDY) * 0.005))
            }
        }
        
        // Scroll wheel to zoom
        let scrollDelta = Mouse.getDWheel()
        cameraDistance = max(10.0, min(200.0, cameraDistance - Float(scrollDelta) * 0.5))
        
        // WASD keys to move target
        let moveSpeed: Float = 0.5
        if Keyboard.isKeyPressed(KeyCodes.w) {
            targetPosition.z += moveSpeed  // W moves forward (closer)
        }
        if Keyboard.isKeyPressed(KeyCodes.s) {
            targetPosition.z -= moveSpeed  // S moves backward (away)
        }
        if Keyboard.isKeyPressed(KeyCodes.a) {
            targetPosition.x -= moveSpeed
        }
        if Keyboard.isKeyPressed(KeyCodes.d) {
            targetPosition.x += moveSpeed
        }
        if Keyboard.isKeyPressed(KeyCodes.q) {
            targetPosition.y -= moveSpeed
        }
        if Keyboard.isKeyPressed(KeyCodes.e) {
            targetPosition.y += moveSpeed
        }
        
        // Arrow keys for camera rotation
        let yawSpeed: Float = 0.02
        let pitchSpeed: Float = 0.02
        
        // Left/Right arrows: Camera yaw (left/right turn)
        if Keyboard.isKeyPressed(KeyCodes.leftArrow) {
            cameraRotationY -= yawSpeed
        }
        if Keyboard.isKeyPressed(KeyCodes.rightArrow) {
            cameraRotationY += yawSpeed
        }
        
        // Up/Down arrows: Camera pitch (look up/down)
        if Keyboard.isKeyPressed(KeyCodes.upArrow) {
            cameraRotationX = max(-Float.pi/2 + 0.1, min(Float.pi/2 - 0.1, cameraRotationX - pitchSpeed))
        }
        if Keyboard.isKeyPressed(KeyCodes.downArrow) {
            cameraRotationX = max(-Float.pi/2 + 0.1, min(Float.pi/2 - 0.1, cameraRotationX + pitchSpeed))
        }
        
        // Calculate camera position from spherical coordinates
        let cameraX = targetPosition.x + cameraDistance * sin(cameraRotationX) * sin(cameraRotationY)
        let cameraY = targetPosition.y + cameraDistance * cos(cameraRotationX)
        let cameraZ = targetPosition.z + cameraDistance * sin(cameraRotationX) * cos(cameraRotationY)
        let cameraPosition = SIMD3<Float>(cameraX, cameraY, cameraZ)
        
        let viewMatrix = Transform.look(eye: cameraPosition,
                                        target: targetPosition,
                                        up: SIMD3<Float>(x: 0, y: 1, z: 0))
        #else
        // Auto-rotating camera for iOS/tvOS
        let cameraRotationRadians = Float(frameNumber) * 0.0025 + .pi
        let cameraRotationAxis = SIMD3<Float>(0, 1, 0)
        let cameraRotationMatrix = Transform.rotationMatrix(radians: cameraRotationRadians, axis: cameraRotationAxis)
        
        let viewMatrix = Transform.look(eye: SIMD3<Float>(x: 0, y: 18, z: -50),
                                        target: SIMD3<Float>(x: 0, y: 5, z: 0),
                                        up: SIMD3<Float>(x: 0, y: 1, z: 0))
        let rotatedViewMatrix = viewMatrix * cameraRotationMatrix
        #endif
        
        frameData.view_matrix = viewMatrix
        
        let templeScaleMatrix = Transform.scaleMatrix(SIMD3<Float>(0.1, 0.1, 0.1))
        
        let templeTranslationMatrix = Transform.translationMatrix(SIMD3<Float>(0, -10, 0))
        let templeModelMatrix = templeTranslationMatrix * templeScaleMatrix
        frameData.temple_model_matrix = templeModelMatrix
        frameData.temple_modelview_matrix = viewMatrix * templeModelMatrix
        frameData.temple_normal_matrix = Transform.normalMatrix(from: frameData.temple_modelview_matrix)
        
        // Handle +/- key input to adjust Samus scale (macOS only)
        #if os(macOS)
        let scaleSpeed: Float = 0.1
        if Keyboard.isKeyPressed(KeyCodes.equal) {  // + key
            samusScale += scaleSpeed
        }
        if Keyboard.isKeyPressed(KeyCodes.minus) {  // - key
            samusScale = max(0.1, samusScale - scaleSpeed)  // Prevent negative or zero scale
        }
        #endif
        
        // Calculate Samus model matrices
        // Position Samus at fixed ground level (y: 0) - does NOT move with camera
        // Rotate Samus 180 degrees around Y axis to face the camera
        let samusRotationMatrix = Transform.rotationMatrix(radians: .pi, axis: SIMD3<Float>(0, 1, 0))
        let samusScaleMatrix = Transform.scaleMatrix(SIMD3<Float>(samusScale, samusScale, samusScale))
        let samusTranslationMatrix = Transform.translationMatrix(SIMD3<Float>(0, 0, 0))  // Fixed at world origin, ground level
        let samusModelMatrix = samusTranslationMatrix * samusRotationMatrix * samusScaleMatrix
        frameData.samus_model_matrix = samusModelMatrix
        frameData.samus_modelview_matrix = viewMatrix * samusModelMatrix
        frameData.samus_normal_matrix = Transform.normalMatrix(from: frameData.samus_modelview_matrix)
        
        let skyRotation = Float(frameNumber) * 0.005 - .pi * 0.75
        let skyRotationAxis = SIMD3<Float>(0, 1, 0)
        let skyModelMatrix = Transform.rotationMatrix(radians: skyRotation, axis: skyRotationAxis)
        #if os(macOS)
        frameData.sky_modelview_matrix = viewMatrix * skyModelMatrix
        #else
        frameData.sky_modelview_matrix = cameraRotationMatrix * skyModelMatrix
        #endif
        
        // Enhanced lighting for better visibility
        let sunColor = SIMD4<Float>(1.2, 1.2, 1.1, 1)  // Brighter, slightly warm
        frameData.sun_color = sunColor
        frameData.sun_specular_intensity = 1.5  // Increased specular for more shine
        
        // Update sun direction in view space
        let sunModelPosition = SIMD4<Float>(-0.25, -0.5, 1, 0)
        let sunWorldPosition = skyModelMatrix * sunModelPosition
        let sunWorldDirection = -sunWorldPosition
        
        frameData.sun_eye_direction = viewMatrix * sunWorldDirection
        
        let directionalLightUpVector = normalize((skyModelMatrix * SIMD4<Float>(0, 1, 1, 1)).xyz)
        let shadowViewMatrix = Transform.look(eye: sunWorldDirection.xyz / 10, target: .zero, up: directionalLightUpVector)
        let shadowModelViewMatrix = shadowViewMatrix * templeModelMatrix
        frameData.shadow_mvp_matrix = shadowProjectionMatrix * shadowModelViewMatrix
        
        // Calculate Samus shadow MVP
        let samusShadowModelViewMatrix = shadowViewMatrix * samusModelMatrix
        frameData.samus_shadow_mvp_matrix = shadowProjectionMatrix * samusShadowModelViewMatrix
        
        // When calculating texture coordinates to sample from shadow map, flip the y/t coordinate and
        // convert from the [-1, 1] range of clip coordinates to [0, 1] range of
        // used for texture sampling
        let shadowScale = Transform.scaleMatrix(.init(0.5, -0.5, 1))
        let shadowTranslate = Transform.translationMatrix(.init(0.5, 0.5, 0))
        let shadowTransform = shadowTranslate * shadowScale
        
        frameData.shadow_mvp_xform_matrix = shadowTransform * frameData.shadow_mvp_matrix
        frameData.samus_shadow_mvp_xform_matrix = shadowTransform * frameData.samus_shadow_mvp_matrix
        
        frameData.fairy_size = 0.4
        
        currentBufferIndex = (currentBufferIndex + 1) % maxFramesInFlight
        
        frameDataBuffers[currentBufferIndex].assign(frameData)
        
        updateLights(frameNumber: frameNumber, modelViewMatrix: frameData.temple_modelview_matrix)
    }
    
    func setGBufferTextures(renderEncoder: MTLRenderCommandEncoder) {
        renderEncoder.setFragmentTexture(gBufferTextures.albedoSpecular, index: Int(AAPLRenderTargetAlbedo.rawValue))
        renderEncoder.setFragmentTexture(gBufferTextures.normalShadow, index: Int(AAPLRenderTargetNormal.rawValue))
        renderEncoder.setFragmentTexture(gBufferTextures.depth, index: Int(AAPLRenderTargetDepth.rawValue))
    }
    
    func setGBufferTextures(_ renderPassDescriptor: MTLRenderPassDescriptor) {
        renderPassDescriptor.colorAttachments[Int(AAPLRenderTargetAlbedo.rawValue)].texture = gBufferTextures.albedoSpecular
        
        renderPassDescriptor.colorAttachments[Int(AAPLRenderTargetNormal.rawValue)].texture = gBufferTextures.normalShadow
        
        renderPassDescriptor.colorAttachments[Int(AAPLRenderTargetDepth.rawValue)].texture = gBufferTextures.depth
    }
    
}
