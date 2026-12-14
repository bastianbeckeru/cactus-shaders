// Pixel: clouds drawn in the sky pass instead of vanilla's cloud geometry (shaders.properties turns
// vanilla clouds off). Same layout as vanilla: Minecraft's own clouds.png (or the resource pack's),
// one texel per 12x12 block cell, at the dimension's cloud height, drifting west. What changes:
// smooth rounded edges, light that darkens thick parts, sunset color, and a fade into the distance.
// Being part of the sky, they also show in the water reflection and through the water from below.
// Cost: 8 reads of a tiny texture per sky pixel (none where the sky is hidden by terrain).

#ifndef PIXEL_CLOUD_LAYER
#define PIXEL_CLOUD_LAYER

uniform sampler2D cloudtex;
uniform float cloudHeight;

// Sunset tints (relative, brightness kept): peach where the low sun reaches, dusty blue in shade.
const vec3 CLOUD_SUNSET_LIT   = vec3(1.15, 0.88, 0.70);
const vec3 CLOUD_SUNSET_SHADE = vec3(0.80, 0.86, 1.05);

// 0-1 cloud coverage at absolute world xz, smoothly interpolated between the 12-block cells.
// time: seconds (frameTimeCounter). The drift of 3072 blocks (one texture repeat) per hour makes
// the hourly wrap of frameTimeCounter seamless; about 0.85 blocks per second, close to vanilla.
float cloudCoverage(vec2 xz, float time)
{
    vec2 p = vec2(xz.x + time * 0.85333333, xz.y) / 12.0 - 0.5;
    vec2 i = floor(p);
    vec2 f = p - i;
    f = f * f * (3.0 - 2.0 * f);
    const float S = 1.0 / 256.0;
    vec2 uv = (i + 0.5) * S;
    float a = texture2D(cloudtex, fract(uv)).r;
    float b = texture2D(cloudtex, fract(uv + vec2(S, 0.0))).r;
    float c = texture2D(cloudtex, fract(uv + vec2(0.0, S))).r;
    float d = texture2D(cloudtex, fract(uv + vec2(S, S))).r;
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// Where the view ray dir (world, normalized) meets the cloud layer: xz hit point and distance.
// Returns false if it never does (looking away from the layer).
bool cloudHit(vec3 dir, vec3 camPos, out vec2 hit, out float t)
{
    float dy = cloudHeight - camPos.y;
    t = dy / dir.y;
    hit = camPos.xz + dir.xz * t;
    return dir.y * dy > 0.0 && t < 1400.0;
}

// Opacity of the edge band: sharper up close, softer far away (which also hides aliasing).
float cloudAlpha(float cov, float t)
{
    float w = min(0.06 + 0.3 * CLOUD_SOFTNESS + t / 2500.0, 0.5);
    return smoothstep(0.5 - w, 0.5 + w, cov) * (1.0 - smoothstep(300.0, 1400.0, t)) * 0.9;
}

// Opacity only (sun, moon and stars behind the clouds).
float cloudOpacity(vec3 dir, vec3 camPos, float time)
{
    vec2 hit; float t;
    if (!cloudHit(dir, camPos, hit, t)) return 0.0;
    return cloudAlpha(cloudCoverage(hit, time), t);
}

// sRGB color and opacity of the clouds along dir. sunDir: world sun direction. shaded: false skips
// the thickness lookup (4 reads), for reflections where the detail is not visible.
vec4 cloudLayer(vec3 dir, vec3 camPos, float time, vec3 sunDir, float rain, float sunset, bool shaded)
{
    vec2 hit; float t;
    if (!cloudHit(dir, camPos, hit, t)) return vec4(0.0);
    float cov = cloudCoverage(hit, time);
    float a = cloudAlpha(cov, t);
    if (a <= 0.0) return vec4(0.0);

    //Vanilla cloud color: white by day, dark blue-gray at night, gray in rain.
    float f = clamp(sunDir.y * 2.0 + 0.5, 0.0, 1.0);
    vec3 col = vec3(f * 0.9 + 0.1, f * 0.9 + 0.1, f * 0.85 + 0.15);
    col = mix(col, vec3(dot(col, vec3(0.3, 0.59, 0.11)) * 0.6), rain * 0.95);

    //Thickness toward the light (sun by day, moon by night): coverage a slab's width toward it.
    //Thin edges glow a little, the middle of large clouds is shaded.
    vec3 L = (sunDir.y > -0.05) ? sunDir : -sunDir;
    vec2 toL = L.xz / max(L.y, 0.25) * 6.0;
    float occ = (shaded ? cloudCoverage(hit + toL, time) : 0.5) * cov;
    col *= mix(1.08, 0.80, occ);

    //Sunset: peach where the low sun reaches the cloud, dusty blue where it is shaded, brighter
    //near the sun (thin cloud scatters sunlight forward).
    if (sunset > 0.0)
    {
        const vec3 W = vec3(0.2126, 0.7152, 0.0722);
        float lit = clamp(0.75 - 0.6 * sunDir.y * sign(dir.y), 0.0, 1.0) * mix(1.0, 0.6, occ);
        vec3 tint = mix(CLOUD_SUNSET_SHADE / dot(CLOUD_SUNSET_SHADE, W), CLOUD_SUNSET_LIT / dot(CLOUD_SUNSET_LIT, W), lit);
        float c = max(dot(dir, sunDir), 0.0);
        float c2 = c * c;
        float c4 = c2 * c2;
        tint *= 1.0 + 0.6 * c4 * c4;
        col = mix(col, col * tint, sunset * 0.85);
    }
    return vec4(col, a);
}

#endif
