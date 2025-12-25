struct MaterialData: sizeable {
    public var color: float4 = Colors.White
    public var glossiness: Float = 2
    
    // PBR Properties
    public var albedo: float3 = float3(1, 1, 1)  // Base color
    public var metallic: Float = 0.0               // 0 = non-metal, 1 = metal
    public var roughness: Float = 0.5             // 0 = smooth, 1 = rough
}
