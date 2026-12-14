// Cactus: clouds drawn over the visible sky in the deferred pass instead of vanilla's cloud geometry (shaders.properties turns
// vanilla clouds off). Same layout as vanilla: Minecraft's own clouds.png (or the resource pack's),
// one texel per 12x12 block cell, at the dimension's cloud height, drifting west. What changes:
// smooth rounded edges, light that darkens thick parts, sunset color, and a fade into the distance.
// Being part of the sky, they also show in the water reflection and through the water from below.
// Cost: 8 reads of a tiny texture per visible sky pixel (none where terrain hides the sky).

#ifndef CACTUS_CLOUD_LAYER
#define CACTUS_CLOUD_LAYER

uniform sampler2D cloudtex;
uniform float cloudHeight;
//Clouds only in dimensions with a sky (the Overworld); never in the Nether or the End.
uniform bool hasSkylight;

// Sunset tints (relative, brightness kept): peach where the low sun reaches, dusty blue in shade.
const vec3 CLOUD_SUNSET_LIT   = vec3(1.15, 0.88, 0.70);
const vec3 CLOUD_SUNSET_SHADE = vec3(0.80, 0.86, 1.05);
// Clouds right around the low sun glow orange, like the sky behind them.
const vec3 CLOUD_SUNSET_GLOW  = vec3(1.25, 0.75, 0.45);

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
    return hasSkylight && dir.y * dy > 0.0 && t < 800.0;
}

// Opacity. The coverage threshold sets how much of the sky is cloud: 0.5 is the vanilla outline,
// higher shrinks every cloud and drops most one-cell specks. The edge band is sharper up close and
// softer far away (which also hides aliasing). Clouds fade out from 200 to 800 blocks, so the
// horizon stays clear instead of filling with tiny distant clouds.
float cloudAlpha(float cov, float t)
{
    float th = 0.5 + (1.0 - CLOUD_AMOUNT) * 0.4;
    float w = min(0.06 + 0.3 * CLOUD_SOFTNESS + t / 1500.0, 0.98 - th);
    return smoothstep(th - w, th + w, cov) * (1.0 - smoothstep(200.0, 800.0, t)) * 0.9;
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

    //Volume: the middle of large clouds is thicker, so darker and slightly cool underneath; more
    //so where the light (sun by day, moon by night) crosses more cloud. Edges stay bright. Under
    //rain the layer is evenly gray.
    vec3 L = (sunDir.y > -0.05) ? sunDir : -sunDir;
    vec2 toL = L.xz / max(L.y, 0.25) * 6.0;
    float occ = (shaded ? cloudCoverage(hit + toL, time) : 0.5) * cov;
    float thick = smoothstep(0.6, 1.0, cov);
    float shade = mix(1.06 - 0.16 * thick - 0.12 * occ, 1.0, rain * 0.8);
    col *= shade * mix(vec3(1.0), vec3(0.94, 0.96, 1.02), thick * (1.0 - rain));

    //Sunset: peach where the low sun reaches the cloud, dusty blue where it is shaded, brighter
    //near the sun (thin cloud scatters sunlight forward).
    if (sunset > 0.0)
    {
        const vec3 W = vec3(0.2126, 0.7152, 0.0722);
        float c = max(dot(dir, sunDir), 0.0);
        float c2 = c * c;
        float c4 = c2 * c2;
        //Within about 45 degrees of the sun, clouds are lit through even where they are thick.
        float lit = clamp(0.75 - 0.6 * sunDir.y * sign(dir.y), 0.0, 1.0) * mix(1.0, 0.6, occ);
        lit = max(lit, c4);
        vec3 tint = mix(CLOUD_SUNSET_SHADE / dot(CLOUD_SUNSET_SHADE, W), CLOUD_SUNSET_LIT / dot(CLOUD_SUNSET_LIT, W), lit);
        tint = mix(tint, CLOUD_SUNSET_GLOW / dot(CLOUD_SUNSET_GLOW, W), c4 * 0.7);
        tint *= 1.0 + 0.6 * c4 * c4;
        col = mix(col, col * tint, sunset * 0.85);
    }
    return vec4(col, a);
}

#endif
