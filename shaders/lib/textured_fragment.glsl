// Cactus: shared body of gbuffers_textured and gbuffers_water. Water code is compiled only
// when WATER_PROGRAM is defined.

#include "/lib/settings.glsl"
#include "/lib/lighting.glsl"
#include "/lib/atmosphere.glsl"
#include "/lib/underwater.glsl"
#ifdef SHADOWS
#include "/lib/shadows.glsl"
#endif

#ifdef WATER_PROGRAM
#include "/lib/sky.glsl"
#include "/lib/water.glsl"
#ifdef CACTUS_CLOUDS
#include "/lib/clouds.glsl"
#endif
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
uniform mat4 gbufferProjection;

//Distance along the view axis for a depth buffer value (no matrix inverse needed).
float linearDepth(float depth)
{
    return gbufferProjection[3][2] / (gbufferProjection[2][2] + 2.0 * depth - 1.0);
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
#ifdef HAND_LIGHT
//Light level (0-15) of the items in the main and off hand: torches, lanterns, glowstone...
uniform int heldBlockLightValue;
uniform int heldBlockLightValue2;
#endif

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
varying float emissive;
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
    //Camera in water: lighting trusts the shadow map more than the dimmed sky light (lighting.glsl).
    float wet = (isEyeInWater == 1) ? 1.0 : 0.0;
#ifdef SHADOWS
    if (sunInfo.y > 0.001 && coord1.y > mix(0.3, 0.06, wet))
        sunVis = mix(1.0, shadowVisibility(shadowClip, sunInfo.x, foliage), sunInfo.y);
#endif

    //Lightmap coordinate, with the held light added as block light.
    vec2 lm = coord1;
#ifdef HAND_LIGHT
    //Like a placed torch: one light level less per block of distance from the player, through the
    //same vanilla light curve and warm tint as block light.
    float held = float(max(heldBlockLightValue, heldBlockLightValue2));
    if (held > 0.0)
    {
        float level = clamp((held * HAND_LIGHT_REACH - gl_FogFragCoord) / 15.0, 0.0, 1.0);
        lm.x = max(lm.x, LM_MIN + level * 15.0 / 16.0);
    }
#endif

    vec3 light = surfaceLight(lightmap, lm, directLight, ambientLight, sunVis, wet) * (1.0 - blindness);
    vec3 col = toLinear(albedo.rgb) * light;

    //Light sources: the bright part of the texture (flame, lamp glass, glowstone) glows on its own,
    //warm, so the source stands out from the wall it lights. The stick of a torch does not.
    if (emissive > 0.5)
    {
        float l = dot(albedo.rgb, vec3(0.2126, 0.7152, 0.0722));
        col += toLinear(albedo.rgb) * smoothstep(0.45, 0.85, l) * EMISSIVE_STRENGTH * (1.0 - blindness);
    }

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
        if (abs(n0.y) > 0.5)
        {
            //Seen from below they are calmer: strong ripples turn the mirror image into a marble.
            float waves = WATER_WAVES * 0.5 * NdotE * (1.0 - smoothstep(24.0, 96.0, dist)) * (above ? 1.0 : 0.35);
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

        //Absorption by the depth of water between the surface and what is behind it. Both points
        //lie on (nearly) the same view ray, so the view-axis depth difference scales to distance.
        float thickness = 0.0;
        if (above)
        {
            float zWater = linearDepth(gl_FragCoord.z);
            thickness = (bottomDepth >= 1.0) ? 256.0 :
                max(linearDepth(bottomDepth) - zWater, 0.0) * dist / max(zWater, 0.001);
        }
        vec3 T = exp(-thickness * WATER_DENSITY * WATER_ABSORB);

        //Light scattered by the water itself: dark teal, optionally tinted by the biome water
        //color and the vanilla texture, lit like any surface.
        vec3 biome = color.rgb / max(dot(color.rgb, W), 0.001);
        vec3 scatter = WATER_SCATTER * mix(vec3(1.0), biome, WATER_TINT);
        //Constant condition: the compiler drops both texture reads when the option is 0.
        if (WATER_TEXTURE > 0.0)
        {
            float texL = dot(texture2D(texture, coord0).rgb, W) / max(dot(texture2D(texture, coord0, 4.0).rgb, W), 0.001);
            scatter *= mix(1.0, texL, WATER_TEXTURE);
        }
        vec3 light = surfaceLight(lightmap, lm, directLight, ambientLight, sunVis, wet) * (1.0 - blindness);
        vec3 body = behind * T + scatter * light * (1.0 - T);

        col = body;
        if (above)
        {
            vec3 r = reflect(viewDir, n);
            r.y = abs(r.y);
            //Only faces looking up are a calm mirror. Falling water (sides) and the underside of a
            //water layer seen from the air would otherwise mirror the open sky and its clouds,
            //even deep in a cave or a ravine: they keep a faint, cloudless sky sheen.
            float mirror = smoothstep(0.5, 0.9, n0.y);

            //Sky reflection; where the sky is hidden (under trees, in caves) a dim ambient color.
            float skyOpen = smoothstep(0.4, 0.95, coord1.y);
            vec3 skyRefl = waterSkyReflection(r, skyColor, gl_Fog.color.rgb, sunDirW, rainStrength);
#ifdef CACTUS_CLOUDS
            //Clouds in the reflected sky (same darkening as the sky reflection).
            if (mirror > 0.0)
            {
                vec4 cloud = cloudLayer(r, cameraPosition, frameTimeCounter, sunDirW, rainStrength, sunsetAmount(sunDirW, rainStrength), false);
                skyRefl = mix(skyRefl, toLinear(cloud.rgb) * 0.85, cloud.a * mirror);
            }
#endif
            vec3 refl = mix(ambientLight * 0.35, skyRefl, skyOpen);

#ifdef WATER_SCENE_REFLECTION
            //Shore reflection: project a point far along the reflected ray onto the screen and read
            //the scene copy there. Skipped off screen and where it would show the bottom of the
            //water instead of something above it.
            //Half the ripple slope: the shore image wobbles instead of breaking apart.
            vec3 target = worldPos + reflect(viewDir, normalize(n0 + n)) * 76.0;
            vec4 clip = gbufferProjection * (gbufferModelView * vec4(target, 1.0));
            if (clip.w > 0.0)
            {
                vec2 ruv = clip.xy / clip.w * 0.5 + 0.5;
                vec2 edge = min(ruv, 1.0 - ruv);
                float fade = clamp(min(edge.x, edge.y) * 12.0, 0.0, 1.0);
                ruv = clamp(ruv, 0.0, 1.0);
                float hitDepth = texture2D(depthtex1, ruv).r;
                if (hitDepth < 1.0)
                {
                    //What the screen shows there lies on the camera ray toward target, at the
                    //ratio of view depths (the camera is the origin of worldPos).
                    float hitY = target.y * (linearDepth(hitDepth) / clip.w);
                    fade *= smoothstep(-0.6, 0.2, hitY - worldPos.y);
                }
                fade *= mirror;
                refl = mix(refl, texture2D(colortex4, ruv).rgb, fade);
            }
#endif
            refl *= 1.0 - blindness;

            float F = waterFresnel(dot(-viewDir, n)) * WATER_REFLECTION * mix(0.3, 1.0, mirror);
            float spec = pow(max(dot(r, lightDirW), 0.0), 300.0) * 8.0 * WATER_SPECULAR * sunVis * skyOpen * mirror;
            col = mix(body, refl, F) + specLight * spec;
        }
        else if (isEyeInWater == 1)
        {
            //From below: the world above shows through the surface (refracted by the ripples);
            //at grazing angles the surface turns into a mirror of the water below (total internal
            //reflection, softened so the world above stays visible). The final pass adds the fog
            //between the camera and the surface.
            vec3 nd = (dot(n, viewDir) > 0.0) ? -n : n;
            float cosI = -dot(viewDir, nd);
            float R = mix(0.02, 0.75, 1.0 - smoothstep(0.25, 0.65, cosI));

            vec3 deep = underwaterColor(skyColor, float(eyeBrightnessSmooth.y) / 240.0);
            vec3 refl = deep;
#ifdef WATER_SCENE_REFLECTION
            //Mirror image of the underwater scene, one sample like the reflection from above.
            //Skipped where the sample would show something above the water or the sky.
            const float REACH = 16.0;
            vec3 r = reflect(viewDir, normalize(nd + ((n0.y > 0.0) ? -n0 : n0)));
            vec3 target = worldPos + r * REACH;
            vec4 clip = gbufferProjection * (gbufferModelView * vec4(target, 1.0));
            if (clip.w > 0.0)
            {
                vec2 ruv = clip.xy / clip.w * 0.5 + 0.5;
                vec2 edge = min(ruv, 1.0 - ruv);
                float fade = clamp(min(edge.x, edge.y) * 12.0, 0.0, 1.0);
                ruv = clamp(ruv, 0.0, 1.0);
                float hitDepth = texture2D(depthtex1, ruv).r;
                if (hitDepth < 1.0)
                {
                    float hitY = target.y * (linearDepth(hitDepth) / clip.w);
                    fade *= 1.0 - smoothstep(-0.6, 0.2, hitY - worldPos.y);
                }
                else fade = 0.0;
                refl = mix(deep, underwaterFog(texture2D(colortex4, ruv).rgb, REACH, deep) * 0.8, fade);
            }
#endif
            //The world above, seen through the surface, is tinted and a little hazy.
            vec3 above = mix(behind * vec3(0.80, 0.92, 0.96), deep, 0.15);
            col = mix(above, refl, R);
        }
        albedo.a = 1.0;
    }
#endif

    //Enchantment glint. Since Minecraft 26.3, Iris draws it inside the pack's own shader, only
    //where the pack asks for it (mc_hasGlint and mc_sampleGlint are provided by Iris).
#ifdef IRIS_INLINE_GLINT
    if (mc_hasGlint()) col += toLinear(mc_sampleGlint());
#endif

    //Hurt and creeper flashes (skipped, with their color conversion, when nothing flashes).
    if (entityColor.a > 0.0) col = mix(col, toLinear(entityColor.rgb), entityColor.a);

    //Underwater: water absorption and scattering. Lava and powder snow: vanilla fog. Otherwise
    //eased fog plus distance haze.
    if (isEyeInWater == 1)
    {
        //Underwater fog is added in the final pass.
    }
    else if (isEyeInWater > 1)
    {
        float fog = 1.0 - exp(-gl_FogFragCoord * gl_Fog.density);
        col = mix(col, toLinear(gl_Fog.color.rgb), fog);
    }
    else
    {
        float skyAtEye = float(eyeBrightnessSmooth.y) / 240.0;
        col = applyAtmosphere(col, gl_FogFragCoord, far, skyAtEye, fogColor, hazeMul);
    }

    gl_FragData[0] = vec4(col, albedo.a);
}
