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
#include "/lib/screen.glsl"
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
uniform mat4 gbufferModelViewInverse;
//World sun direction; the highlight's light (sun, or the moon at night) direction and full color,
//linear. Per frame (shaders.properties).
uniform vec3 pxSunDir;
uniform vec3 pxSpecDir;
uniform vec3 pxSpecLight;
//Screen-space reflections read one point of the screen, on the camera ray toward a point far
//along the reflected ray. What the screen shows there can be something much nearer the camera
//(a tree next to the player, in front of distant water): it is not on the reflected ray, which
//only moves away from the camera horizontally (reflection off level water keeps the horizontal
//direction). Usable: points over half a block beyond the water point along the ray; not: points over
//half a block before it. A looser margin let a tree standing just before the water (a birch beside
//the player) show up in that water, as a patch of the wrong scene.
//Horizontal distance from the water point to hit along the ray; rLen: the ray's horizontal length.
float reflectionAlong(vec3 hit, vec3 waterPos, vec3 r, float rLen)
{
    return dot(hit.xz - waterPos.xz, r.xz) / rLen;
}

//How usable the scene at screen uv is as the reflection of water point waterPos along r: the sky
//always; terrain if it stands above the water, is not before the water point (see above) and
//lies near the ray's height at its distance.
//The read point sits 76 blocks out along the ray, so for something just past the water point (a
//tree beside the player, a few blocks off) the screen shows it far above where the ray passes:
//its image would land on the wrong water, a window onto another place. Far shores agree with the
//ray within a fraction of their distance; such near mismatches do not, so things within a few
//blocks of the camera must pass a height check.
//x: usable 0-1. y: 1 if it is terrain (which hides the sun), 0 for the sky. z: how much the shown
//thing is not on the ray (a near object in front, or off the ray's height; 0-1). w: distance from
//the water point to what is shown.
vec4 reflectionValid(vec2 uv, vec3 waterPos, vec3 r)
{
    float d = texture2D(depthtex1, uv).r;
    if (d >= 1.0) return vec4(1.0, 0.0, 0.0, 256.0);
    //Camera-relative world position of what the screen shows at uv.
    vec3 view = vec3((uv * 2.0 - 1.0) / vec2(gbufferProjection[0][0], gbufferProjection[1][1]), -1.0) * linearDepth(d);
    vec3 hit = mat3(gbufferModelViewInverse) * view;
    float rLen = max(length(r.xz), 0.05);
    float along = reflectionAlong(hit, waterPos, r, rLen);
    float ahead = smoothstep(-0.5, 0.5, along);
    //Height of the ray above the water once it is level with the hit, against the hit's height.
    float rayH = min(max(along, 0.0) * r.y / rLen, 256.0);
    float gap = abs(hit.y - waterPos.y - rayH);
    float onRay = 1.0 - smoothstep(0.4 * along + 1.0, 0.8 * along + 2.0, gap);
    //Only near things land far off: past 16 blocks the 76-block read agrees well enough, and
    //judging them made distant trees blink as the camera moved up and down (a jump) or vanish
    //when looking down at the water.
    float use = ahead * mix(onRay, 1.0, smoothstep(6.0, 16.0, length(hit)));
    return vec4(smoothstep(-0.6, 0.2, hit.y - waterPos.y) * use, 1.0, 1.0 - use, length(hit - waterPos));
}
varying float isWater;
varying vec3 worldPos;
varying vec3 worldNormal;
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
varying vec3 blockLightV;
#ifdef WATER_PROGRAM
varying vec3 ambientSky;
#endif
varying vec3 fogColor;
//Distance haze multiplier and 0-1 daylight (0 at night and in rain), per frame (shaders.properties).
uniform float pxHazeMul;
#ifdef SHADOWS
uniform float pxDaylight;
varying vec3 shadowClip;
varying float sunNdotL;
#endif

#ifdef WATER_PROGRAM
//Reflection on a surface looking up (water or ice), seen from the air: sky, clouds and, with
//WATER_SCENE_REFLECTION, the shore from the scene copy. Linear.
//r: reflected view ray (sky, clouds). rs: smoother reflected ray for the scene image: one screen
//sample per pixel breaks apart under full ripples, so the shore image only wobbles gently.
//mirror: 1 on faces looking up, 0 on sides (a faint, cloudless sky sheen there).
//skyOpen: how open the sky is here. terrainShown: how much of the reflection is terrain, which
//hides the reflected sun.
//blurMul: scales the shore blur (smooth ice blurs less than rippled water).
vec3 surfaceReflection(vec3 r, vec3 rs, float mirror, float blurMul, out float skyOpen, out float terrainShown)
{
    //Sky reflection; where the sky is hidden (under trees, in caves) a dim ambient color.
    skyOpen = smoothstep(0.4, 0.95, coord1.y);
    vec3 skyRefl = waterSkyReflection(r, skyColor, gl_Fog.color.rgb, pxSunDir, rainStrength);
#ifdef CACTUS_CLOUDS
    //Clouds in the reflected sky (same darkening as the sky reflection).
    if (mirror > 0.0)
    {
        vec4 cloud = cloudLayer(r, cameraPosition, frameTimeCounter, pxSunDir, rainStrength, false);
        skyRefl = mix(skyRefl, toLinear(cloud.rgb) * 0.85, cloud.a * mirror);
    }
#endif
    vec3 refl = mix(ambientSky * 0.35, skyRefl, skyOpen);
    //How much of the reflection shows terrain instead of sky: that terrain hides the
    //reflected sun.
    terrainShown = 0.0;

#ifdef WATER_SCENE_REFLECTION
    //Shore reflection: project a point far along the reflected ray onto the screen and read
    //the scene copy there. Skipped off screen and where it would show the bottom of the
    //water instead of something above it.
    vec3 target = worldPos + rs * 76.0;
    vec4 clip = gbufferProjection * (gbufferModelView * vec4(target, 1.0));
    if (clip.w > 0.0)
    {
        vec2 ruv = clip.xy / clip.w * 0.5 + 0.5;
        //Eased fade over the outer 10% of the screen, so the image does not end in a line.
        vec2 edge = min(ruv, 1.0 - ruv);
        float fade = smoothstep(0.0, 0.1, min(edge.x, edge.y));
        ruv = clamp(ruv, 0.0, 1.0);
        vec4 valid = reflectionValid(ruv, worldPos, rs);
        //Something near the camera (a tree next to the player) hides the part of the scene
        //the ray reflects. That part is not on screen at all: every screen-space reflection
        //has this blind spot. One cheap try for a stand-in: the far shoreline straight ahead
        //along the ray (the ray kept level, so it lands under the occluder's crown). One
        //extra depth read, only on these pixels. (Searching sideways too pulled in scenery
        //from elsewhere: a window onto another place.)
        if (valid.x < 0.99 && valid.z > 0.01)
        {
            vec3 level = normalize(vec3(rs.x, 0.0, rs.z));
            vec4 lc = gbufferProjection * (gbufferModelView * vec4(worldPos + level * 76.0 + vec3(0.0, 1.0, 0.0), 1.0));
            vec2 c = clamp(lc.xy / max(lc.w, 1e-4) * 0.5 + 0.5, 0.0, 1.0);
            vec4 vc = lc.w > 0.0 ? reflectionValid(c, worldPos, rs) : vec4(0.0, 1.0, 1.0, 256.0);
            if (vc.x > valid.x)
            {
                ruv = c;
                valid = vc;
            }
        }
        fade *= mirror;
        terrainShown = fade * valid.y;
        //Blur from the scene copy's mipmaps (built once per frame by deferred1): one read,
        //like a sharp sample. Sharp where things touch the water, softer the farther the
        //reflected thing is, as on real rippled water.
#ifdef WATER_REFLECTION_BLUR
        float blur = REFLECTION_BLUR * blurMul * mix(0.4, 1.0, smoothstep(2.0, 40.0, valid.w));
        vec3 scene = texture2D(colortex4, ruv, blur).rgb;
#else
        vec3 scene = texture2D(colortex4, ruv, -8.0).rgb;
#endif
        //Still hidden: a guess from the ray's height. Low rays usually meet the far shore
        //(a dim shore tone), high rays the sky; the blend follows the ray smoothly, so the
        //blind spot shows neither a seam nor a patch.
        vec3 hidden = mix(refl, mix(ambientSky * 0.35, refl, smoothstep(0.05, 0.3, rs.y)), valid.z);
        refl = mix(refl, mix(hidden, scene, valid.x), fade);
    }
#endif
    return refl;
}
#endif

void main()
{
    vec4 tex = texture2D(texture, coord0);
    vec4 albedo = color * tex;

    //1 in direct sun, 0 in shadow. Skipped at night, in rain and where no sky light reaches.
    float sunVis = 1.0;
    //Camera in water: lighting trusts the shadow map more than the dimmed sky light (lighting.glsl).
    float wet = (isEyeInWater == 1) ? 1.0 : 0.0;
#ifdef SHADOWS
    if (pxDaylight > 0.001 && coord1.y > mix(0.3, 0.06, wet))
        sunVis = mix(1.0, shadowVisibility(shadowClip, sunNdotL, foliage), pxDaylight);
#endif

    //Block light from the vertices (as vanilla), or per pixel with a light in the hand.
    vec3 block = blockLightV;
#ifdef HAND_LIGHT
    //Like a placed torch: one light level less per block of distance from the player, through the
    //same vanilla light curve and warm tint as block light. The condition is the same for the whole
    //frame, so the extra lightmap read is only paid while holding a light, and only within its reach.
    float held = float(max(heldBlockLightValue, heldBlockLightValue2));
    if (held * HAND_LIGHT_REACH > gl_FogFragCoord)
    {
        float level = clamp((held * HAND_LIGHT_REACH - gl_FogFragCoord) / 15.0, 0.0, 1.0);
        block = blockLight(lightmap, max(coord1.x, LM_MIN + level * 15.0 / 16.0));
    }
#endif

    //Sky and sun light come masked by the sky light level from the vertex shader.
    vec3 light = (block + ambientLight + directLight * sunVis) * (1.0 - blindness);
    vec3 col = toLinear(albedo.rgb) * light;

    //Light sources: the bright part of the texture (flame, lamp glass, glowstone) glows on its own,
    //warm, so the source stands out from the wall it lights. The stick of a torch does not.
    if (emissive > 0.5)
    {
        col += toLinear(albedo.rgb) * smoothstep(0.45, 0.85, luma(albedo.rgb)) * EMISSIVE_STRENGTH * (1.0 - blindness);
    }

#ifdef WATER_PROGRAM
    if (isWater > 0.5 && isWater < 1.5)
    {
        vec2 uv = gl_FragCoord.xy / vec2(viewWidth, viewHeight);
        vec3 viewDir = normalize(worldPos);
        float dist = gl_FogFragCoord;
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
        //Sharp reads of the scene copy carry a -8 bias, i.e. always its full-size level: it has
        //mipmaps (for the soft reflection), and the GPU would otherwise pick a blurry level where
        //the lookup jumps between neighboring pixels (refraction fallback, reflection edges).
        vec3 behind = texture2D(colortex4, uvR, -8.0).rgb;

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
        vec3 biome = color.rgb / max(luma(color.rgb), 0.001);
        vec3 scatter = WATER_SCATTER * mix(vec3(1.0), biome, WATER_TINT);
        //Constant condition: the compiler drops the blurred read when the option is 0.
        if (WATER_TEXTURE > 0.0)
        {
            float texL = luma(tex.rgb) / max(luma(texture2D(texture, coord0, 4.0).rgb), 0.001);
            scatter *= mix(1.0, texL, WATER_TEXTURE);
        }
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

            vec3 rs = reflect(viewDir, normalize(mix(n0, n, 0.25)));
            float skyOpen, terrainShown;
            vec3 refl = surfaceReflection(r, rs, mirror, 1.0, skyOpen, terrainShown);
            refl *= 1.0 - blindness;

            float F = waterFresnel(dot(-viewDir, n)) * WATER_REFLECTION * mix(0.3, 1.0, mirror);
            float spec = pow(max(dot(r, pxSpecDir), 0.0), 300.0) * 8.0 * WATER_SPECULAR * sunVis * skyOpen * mirror * (1.0 - terrainShown);
            col = mix(body, refl, F) + pxSpecLight * spec;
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
                    vec3 hit = target * (linearDepth(hitDepth) / clip.w);
                    fade *= 1.0 - smoothstep(-0.6, 0.2, hit.y - worldPos.y);
                    fade *= smoothstep(-0.5, 0.5, reflectionAlong(hit, worldPos, r, max(length(r.xz), 0.05)));
                }
                else fade = 0.0;
                refl = mix(deep, underwaterFog(texture2D(colortex4, ruv, -8.0).rgb, REACH, deep) * 0.8, fade);
            }
#endif
            //The world above, seen through the surface, is tinted and a little hazy.
            vec3 above = mix(behind * vec3(0.80, 0.92, 0.96), deep, 0.15);
            col = mix(above, refl, R);
        }
        albedo.a = 1.0;
    }
    else if (isWater > 1.5 && isEyeInWater == 0)
    {
        //Ice, seen from the air: as reflective as water (nearly the same refractive index) but
        //smooth, a frozen faint relief instead of moving ripples. Seen straight down the ice and
        //the water under it show; toward the horizon the reflection takes over. Translucent: the
        //reflection also makes the ice more opaque, so blending does not wash it out.
        vec3 viewDir = normalize(worldPos);
        vec3 n0 = normalize(worldNormal);
        float mirror = smoothstep(0.5, 0.9, n0.y);
        vec3 n = (mirror > 0.0) ? waterNormal(worldPos.xz + cameraPosition.xz, 0.0, 0.12) : n0;
        vec3 r = reflect(viewDir, n);
        r.y = abs(r.y);
        float skyOpen, terrainShown;
        vec3 refl = surfaceReflection(r, reflect(viewDir, n0), mirror, 0.5, skyOpen, terrainShown) * (1.0 - blindness);

        float F = waterFresnel(dot(-viewDir, n)) * WATER_REFLECTION * mix(0.3, 1.0, mirror);
        //A sharper highlight than on water: the surface is smoother.
        float spec = pow(max(dot(r, pxSpecDir), 0.0), 600.0) * 12.0 * WATER_SPECULAR * sunVis * skyOpen * mirror * (1.0 - terrainShown);
        //Blended result = (1 - F) * (ice over what is behind) + F * reflection + highlight.
        float a = mix(albedo.a, 1.0, F);
        col = ((1.0 - F) * albedo.a * col + F * refl + pxSpecLight * spec) / max(a, 0.001);
        albedo.a = a;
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
    //(Underwater fog is added in the final pass.)
    if (isEyeInWater > 1)
    {
        float fog = 1.0 - exp(-gl_FogFragCoord * gl_Fog.density);
        col = mix(col, toLinear(gl_Fog.color.rgb), fog);
    }
    else if (isEyeInWater == 0)
    {
        float skyAtEye = float(eyeBrightnessSmooth.y) / 240.0;
        col = applyAtmosphere(col, gl_FogFragCoord, far, skyAtEye, fogColor, pxHazeMul);
    }

    gl_FragData[0] = vec4(col, albedo.a);
}
