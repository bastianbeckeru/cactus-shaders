// Cactus: shadow map space shared by the shadow pass and the lookup.

// Higher values spend more shadow map resolution near the player.
const float SHADOW_DISTORT = 0.85;
// Squeezes depth so the whole shadow range fits with good precision.
const float SHADOW_DEPTH_SCALE = 0.2;

// Distortion factor of a shadow clip-space position (lower = more resolution).
float shadowDistortFactor(vec2 p)
{
    return length(p) * SHADOW_DISTORT + (1.0 - SHADOW_DISTORT);
}

vec3 distortShadow(vec3 p)
{
    return vec3(p.xy / shadowDistortFactor(p.xy), p.z * SHADOW_DEPTH_SCALE);
}
