#version 120

#include "/lib/settings.glsl"
#include "/lib/time_of_day.glsl"
#ifdef CACTUS_CLOUDS
#include "/lib/clouds.glsl"
uniform vec3 cameraPosition;
uniform float frameTimeCounter;
#endif

uniform sampler2D depthtex0;
uniform mat4 gbufferProjection;
//Sun position in view space; world sun direction, per frame (shaders.properties).
uniform vec3 sunPosition;
uniform vec3 pxSunDir;

uniform float rainStrength;
uniform float blindness;
uniform int isEyeInWater;
uniform float aspectRatio;

varying vec4 color;
varying vec2 coord0;
//Cactus: sun position on screen (0-1) and how strongly it dazzles (0 = not at all).
varying vec2 sunUV;
varying float glare;
varying float sunHeight;

void main()
{
    gl_Position = ftransform();

    color = gl_Color;
    coord0 = (gl_MultiTexCoord0).xy;

    //Cactus: computed once per corner of the screen, not per pixel.
    sunHeight = pxSunDir.y;
    vec4 clip = gbufferProjection * vec4(sunPosition, 1.0);
    sunUV = clip.xy / clip.w * 0.5 + 0.5;
    glare = 0.0;

    //In front of the camera, not underwater, and glare enabled.
    if (SUN_GLARE > 0.0 && sunPosition.z < 0.0 && isEyeInWater == 0 && pxEnd < 0.5)
    {
        //Occlusion: the sun is visible where the depth buffer still shows sky (depth 1).
        float visible = 0.0;
        vec2 r = vec2(0.012 / aspectRatio, 0.012);
        visible += step(0.9999, texture2D(depthtex0, sunUV).r);
        visible += step(0.9999, texture2D(depthtex0, sunUV + vec2( r.x, 0.0)).r);
        visible += step(0.9999, texture2D(depthtex0, sunUV + vec2(-r.x, 0.0)).r);
        visible += step(0.9999, texture2D(depthtex0, sunUV + vec2(0.0,  r.y)).r);
        visible += step(0.9999, texture2D(depthtex0, sunUV + vec2(0.0, -r.y)).r);
        visible *= 0.2;
        //Off-screen samples read garbage: ignore them.
        bool onScreen = all(greaterThan(sunUV, vec2(0.0))) && all(lessThan(sunUV, vec2(1.0)));
        visible *= onScreen ? 1.0 : 0.0;
#ifdef CACTUS_CLOUDS
        //Clouds are painted into the sky (depth 1): check them directly.
        visible *= 1.0 - cloudOpacity(pxSunDir, cameraPosition, frameTimeCounter);
#endif

        //Strongest when the sun is near the center of the view.
        vec2 d = (sunUV - 0.5) * vec2(aspectRatio, 1.0);
        float centered = 1.0 - smoothstep(0.0, 0.9, length(d));

        float day = smoothstep(0.0, 0.15, sunHeight);
        glare = visible * centered * day * (1.0 - rainStrength) * (1.0 - blindness) * SUN_GLARE;
    }
}
