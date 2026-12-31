#version 330

// The level vertex shader: pass world position, both texture coordinate sets
// and a tangent frame to the fragment shader. The first set tiles the colour,
// roughness, metal and normal maps; the second addresses the baked lightmap.

in vec3 vertexPosition;
in vec2 vertexTexCoord;
in vec2 vertexTexCoord2;
in vec3 vertexNormal;
in vec4 vertexTangent;

uniform mat4 mvp;
uniform mat4 matModel;
uniform mat4 matNormal;

out vec3 fragPosition;
out vec2 fragTexCoord;
out vec2 fragTexCoord2;
out vec3 fragNormal;
out vec3 fragTangent;
out vec3 fragBitangent;

void main()
{
    fragPosition = vec3(matModel * vec4(vertexPosition, 1.0));
    fragTexCoord = vertexTexCoord;
    fragTexCoord2 = vertexTexCoord2;
    vec3 n = normalize(vec3(matNormal * vec4(vertexNormal, 0.0)));
    vec3 across = vec3(matNormal * vec4(vertexTangent.xyz, 0.0));
    vec3 t = length(across) > 0.0001 ? normalize(across) : vec3(1.0, 0.0, 0.0);
    fragNormal = n;
    fragTangent = t;
    fragBitangent = cross(n, t) * vertexTangent.w;
    gl_Position = mvp * vec4(vertexPosition, 1.0);
}
