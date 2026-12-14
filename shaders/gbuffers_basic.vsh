/*
    XorDev's "Default Shaderpack"

    This was put together by @XorDev to make it easier for anyone to make their own shaderpacks in Minecraft (Optifine).
    You can do whatever you want with this code! Credit is not necessary, but always appreciated!

    You can find more information about shaders in Optfine here:
    https://github.com/sp614x/optifine/blob/master/OptiFineDoc/doc/shaders.txt

*/
//Declare GL version.
#version 120

//Inverse of the camera's view matrix.
uniform mat4 gbufferModelViewInverse;

//Pass vertex information to fragment shader.
varying vec4 color;

void main()
{
    //Output position and fog (distance from the camera) to fragment shader.
    vec4 viewPos = gl_ModelViewMatrix * gl_Vertex;
    gl_Position = gl_ProjectionMatrix * viewPos;
    gl_FogFragCoord = length(mat3(gbufferModelViewInverse) * viewPos.xyz + gbufferModelViewInverse[3].xyz);

    //Output color to fragment shader.
    color = gl_Color;
}
