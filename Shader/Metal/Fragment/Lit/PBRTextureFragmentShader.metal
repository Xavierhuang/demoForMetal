// Physically Based Rendering (PBR) Fragment Shader with Texture Support
// Uses Cook-Torrance BRDF for physically accurate lighting
// Samples texture for albedo instead of using material color

#include <metal_stdlib>
#include "../../Structs.metal"
#include "PBRHelpers.metal"
using namespace metal;

fragment half4 pbr_texture_fragment_shader(
    const FragmentData IN [[ stage_in ]],
    
    constant MaterialData & materialData [[ buffer(0) ]],
    
    constant LightData * lights [[ buffer(1) ]],
    constant int & lightsCount [[ buffer(2) ]],
    
    // sampler and texture2d coming in their corresponding memory blocks
    sampler sampler2d [[ sampler(0) ]],
    texture2d<float> texture [[ texture(0) ]]
) {
    // Sample texture for albedo
    float4 textureColor = texture.sample(sampler2d, IN.uv);
    float3 albedo = textureColor.rgb * materialData.albedo;  // Multiply by material albedo for tinting
    
    float3 N = normalize(IN.worldNormal.xyz);
    float3 V = normalize(IN.cameraPosition - IN.worldPosition.xyz);
    
    // Calculate F0 (base reflectivity) based on metallic
    float3 F0 = float3(0.04); // Dielectric base reflectivity
    F0 = mix(F0, albedo, materialData.metallic);
    
    float3 Lo = float3(0.0);
    
    // Calculate lighting for each light
    for(int i = 0; i < lightsCount; i++) {
        LightData light = lights[i];
        
        // Calculate light direction and distance
        float3 L = normalize(light.position - IN.worldPosition.xyz);
        float3 H = normalize(V + L);
        float distance = length(light.position - IN.worldPosition.xyz);
        
        // Attenuation
        float attenuation = 1.0 - clamp(distance / light.range, 0.0, 1.0);
        float3 radiance = light.color.rgb * light.intensity * attenuation;
        
        // Cook-Torrance BRDF
        float NDF = distributionGGX(N, H, materialData.roughness);
        float G = geometrySmith(N, V, L, materialData.roughness);
        float3 F = fresnelSchlick(max(dot(H, V), 0.0), F0);
        
        // Specular BRDF
        float3 numerator = NDF * G * F;
        float denominator = 4.0 * max(dot(N, V), 0.0) * max(dot(N, L), 0.0) + 0.0001;
        float3 specular = numerator / denominator;
        
        // Energy conservation
        float3 kS = F;
        float3 kD = float3(1.0) - kS;
        kD *= 1.0 - materialData.metallic;
        
        // Add to outgoing radiance Lo
        float NdotL = max(dot(N, L), 0.0);
        Lo += (kD * albedo / 3.14159265359 + specular) * radiance * NdotL;
    }
    
    // Ambient lighting - bright environment lighting
    float ambientStrength = mix(0.4, 0.6, materialData.metallic);  // High ambient for bright environment
    float3 ambient = float3(ambientStrength) * albedo;
    float3 color = ambient + Lo;
    
    // Tone mapping (simple Reinhard)
    color = color / (color + float3(1.0));
    
    // Gamma correction
    color = pow(color, float3(1.0 / 2.2));
    
    return half4(half3(color), textureColor.a);
}

