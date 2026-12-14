// Pixel: shared body of gbuffers_textured and gbuffers_water. Water code is compiled only
// when WATER_PROGRAM is defined.

#include "/lib/settings.glsl"
#include "/lib/lighting.glsl"
#include "/lib/atmosphere.glsl"
#ifdef SHADOWS
#include "/lib/shadows.glsl"
#endif

#ifdef WATER_PROGRAM
#include "/lib/sky.glsl"
#include "/lib/water.glsl"
uniform vec3 cameraPosition;
uniform vec3 skyColor;
uniform float rainStrength;
uniform float frameTimeCounter;
uniform float viewWidth;
uniform float viewHeight;
//Opaque scene and its depth, before water (see deferred.fsh).
uniform sampler2D colortex4;
uniform sampler2D depthtex1;
uniform mat4 gbufferModelView;
uniform mat4 gbufferModelViewInverse;
uniform mat4 gbufferProjection;
uniform mat4 gbufferProjectionInverse;

vec3 screenToView(vec2 uv, float depth)
{
    vec4 p = gbufferProjectionInverse * vec4(vec3(uv, depth) * 2.0 - 1.0, 1.0);
    return p.xyz / p.w;
}
varying float isWater;
varying vec3 worldPos;
varying vec3 worldNormal;
varying vec3 lightDirW;
varying vec3 specLight;
varying vec3 sunDirW;
#endif

uniform sampler2D texture;
uniform sampler2D lightmap;

//RGB/intensity for hurt entities and flashing creepers.
uniform vec4 entityColor;
uniform float blindness;
//0 = default, 1 = water, 2 = lava.
uniform int isEyeInWater;
//Render distance in blocks and smoothed sky/block light at the camera (0-240).
uniform float far;
uniform ivec2 eyeBrightnessSmooth;

varying vec4 color;
varying vec2 coord0;
varying vec2 coord1;
varying vec3 directLight;
varying float foliage;
varying vec3 ambientLight;
varying vec3 fogColor;
varying float hazeMul;
#ifdef SHADOWS
varying vec3 shadowClip;
varying vec2 sunInfo;
#endif

void main()
{
    vec4 albedo = color * texture2D(texture, coord0);

    //1 in direct sun, 0 in shadow. Skipped at night, in rain and where no sky light reaches.
    float sunVis = 1.0;
#ifdef SHADOWS
    if (sunInfo.y > 0.001 && coord1.y > 0.3)
        sunVis = mix(1.0, shadowVisibility(shadowClip, sunInfo.x, foliage), sunInfo.y);
#endif

    vec3 light = surfaceLight(lightmap, coord1, directLight, ambientLight, sunVis) * (1.0 - blindness);
    vec3 col = toLinear(albedo.rgb) * light;

#ifdef WATER_PROGRAM
    if (isWater > 0.5)
    {
        const vec3 W = vec3(0.2126, 0.7152, 0.0722);
        vec2 uv = gl_FragCoord.xy / vec2(viewWidth, viewHeight);
        vec3 viewDir = normalize(worldPos);
        float dist = length(worldPos);
        vec3 n0 = normalize(worldNormal);
        float NdotE = abs(dot(n0, viewDir));
        bool above = (isEyeInWater == 0);

        //Ripples on top faces, flattened at grazing angles and far away so they do not shimmer.
        vec3 n = n0;
        if (n0.y > 0.5)
        {
            float waves = WATER_WAVES * 0.5 * NdotE * (1.0 - smoothstep(48.0, 128.0, dist));
            n = waterNormal(worldPos.xz + cameraPosition.xz, frameTimeCounter, waves);
        }

        //Refraction: look up the scene slightly displaced by the ripples. If that lands on
        //something in front of the water, fall back to the straight lookup.
        vec2 uvR = clamp(uv + (n.xz - n0.xz) * (WATER_REFRACTION * 0.08 / (1.0 + dist * 0.2)), 0.001, 0.999);
        float bottomDepth = texture2D(depthtex1, uvR).r;
        if (bottomDepth < gl_FragCoord.z)
        {
            uvR = uv;
            bottomDepth = texture2D(depthtex1, uv).r;
        }
        vec3 behind = texture2D(colortex4, uvR).rgb;

        //Absorption by the depth of water between the surface and what is behind it.
        float thickness = 0.0;
        if (above)
            thickness = (bottomDepth >= 1.0) ? 256.0 :
                max(length(screenToView(uvR, bottomDepth)) - length(screenToView(uv, gl_FragCoord.z)), 0.0);
        vec3 T = exp(-thickness * WATER_DENSITY * WATER_ABSORB);

        //Light scattered by the water itself: dark teal, optionally tinted by the biome water
        //color and the vanilla texture, lit like any surface.
        vec3 biome = color.rgb / max(dot(color.rgb, W), 0.001);
        float texL = dot(texture2D(texture, coord0).rgb, W) / max(dot(texture2D(texture, coord0, 4.0).rgb, W), 0.001);
        vec3 scatter = WATER_SCATTER * mix(vec3(1.0), biome, WATER_TINT) * mix(1.0, texL, WATER_TEXTURE);
        vec3 light = surfaceLight(lightmap, coord1, directLight, ambientLight, sunVis) * (1.0 - blindness);
        vec3 body = behind * T + scatter * light * (1.0 - T);

        col = body;
        if (above)
        {
            vec3 r = reflect(viewDir, n);
            r.y = abs(r.y);

            //Sky reflection; where the sky is hidden (under trees, in caves) a dim ambient color.
            float skyOpen = smoothstep(0.4, 0.95, coord1.y);
            vec3 refl = mix(ambientLight * 0.35, waterSkyReflection(r, skyColor, gl_Fog.color.rgb, sunDirW, rainStrength), skyOpen);

#ifdef WATER_SCENE_REFLECTION
            //Shore reflection: project a point far along the reflected ray onto the screen and read
            //the scene copy there. Skipped off screen and where it would show the bottom of the
            //water instead of something above it.
            vec4 clip = gbufferProjection * (gbufferModelView * vec4(worldPos + r * 76.0, 1.0));
            if (clip.w > 0.0)
            {
                vec2 ruv = clip.xy / clip.w * 0.5 + 0.5;
                vec2 edge = min(ruv, 1.0 - ruv);
                float fade = clamp(min(edge.x, edge.y) * 12.0, 0.0, 1.0);
                float hitDepth = texture2D(depthtex1, clamp(ruv, 0.0, 1.0)).r;
                if (hitDepth < 1.0)
                {
                    vec3 hitWorld = (gbufferModelViewInverse * vec4(screenToView(ruv, hitDepth), 1.0)).xyz;
                    fade *= smoothstep(-0.6, 0.2, hitWorld.y - worldPos.y);
                }
                refl = mix(refl, texture2D(colortex4, clamp(ruv, 0.0, 1.0)).rgb, fade);
            }
#endif
            refl *= 1.0 - blindness;

            float F = waterFresnel(dot(-viewDir, n)) * WATER_REFLECTION;
            float spec = pow(max(dot(r, lightDirW), 0.0), 300.0) * 8.0 * WATER_SPECULAR * sunVis * skyOpen;
            col = mix(body, refl, F) + specLight * spec;
        }
        albedo.a = 1.0;
    }
#endif

    //Hurt and creeper flashes.
    col = mix(col, toLinear(entityColor.rgb), entityColor.a);

    //Underwater and in lava: vanilla fog. Otherwise eased fog plus distance haze.
    if (isEyeInWater > 0)
    {
        float fog = 1.0 - exp(-gl_FogFragCoord * gl_Fog.density);
        col = mix(col, toLinear(gl_Fog.color.rgb), fog);
    }
    else
    {
        float skyAtEye = float(eyeBrightnessSmooth.y) / 240.0;
        col = applyAtmosphere(col, gl_FogFragCoord, far, skyAtEye, toLinear(fogColor), hazeMul);
    }

    gl_FragData[0] = vec4(col, albedo.a);
}
