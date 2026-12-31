#version 330

// The level fragment shader. The level shows its own color times the light
// baked in Blender, and nothing else. Moving objects have no lightmap, so they
// are lit by the level's Blender lamps.

in vec3 fragPosition;
in vec2 fragTexCoord;
in vec2 fragTexCoord2;
in vec3 fragNormal;
in vec3 fragTangent;
in vec3 fragBitangent;

uniform sampler2D texture0; // albedo (sRGB)
uniform sampler2D texture1; // metalness
uniform sampler2D texture2; // normal (OpenGL)
uniform sampler2D texture3; // roughness
uniform sampler2D lightmap; // baked light (sRGB, scaled by LIGHT_RANGE)
uniform int baked;           // 1 for the lightmapped level, 2 for the gun
uniform mat4 matView;        // world to eye, set by raylib
uniform vec4 colDiffuse;
uniform vec3 viewPos;
uniform vec3 lightPos[16];   // must match LIGHT_MAX in world.c
uniform vec3 lightColor[16];
uniform int lightCount;

out vec4 finalColor;

const float PI = 3.14159265359;
const float LIGHT_RANGE = 4.0; // must match level.py

float distribution_ggx(float ndh, float rough)
{
    float a = rough * rough;
    float a2 = a * a;
    float d = ndh * ndh * (a2 - 1.0) + 1.0;
    return a2 / (PI * d * d + 0.0001);
}

float geometry_smith(float ndv, float ndl, float rough)
{
    float k = (rough + 1.0) * (rough + 1.0) / 8.0;
    return (ndv / (ndv * (1.0 - k) + k)) * (ndl / (ndl * (1.0 - k) + k));
}

vec3 fresnel(float ct, vec3 f0)
{
    return f0 + (1.0 - f0) * pow(clamp(1.0 - ct, 0.0, 1.0), 5.0);
}

vec3 surface_normal()
{
    vec3 m = texture(texture2, fragTexCoord).rgb * 2.0 - 1.0;
    mat3 tbn = mat3(normalize(fragTangent), normalize(fragBitangent), normalize(fragNormal));
    return normalize(tbn * m);
}

// One lamp's diffuse and highlight.
void one_light(int i, vec3 n, vec3 v, vec3 f0, float rough, out vec3 diff, out vec3 spec)
{
    vec3 ld = lightPos[i] - fragPosition;
    float dist = length(ld);
    vec3 l = ld / dist;
    vec3 h = normalize(v + l);
    float ndl = max(dot(n, l), 0.0);
    float ndv = max(dot(n, v), 0.001);
    float atten = 1.0 / (1.0 + 0.035 * dist * dist);
    vec3 fr = fresnel(max(dot(h, v), 0.0), f0);
    vec3 radiance = lightColor[i] * 4.0 * atten;
    spec = distribution_ggx(max(dot(n, h), 0.0), rough) * geometry_smith(ndv, ndl, rough) * fr
           / (4.0 * ndv * ndl + 0.001) * radiance * ndl;
    diff = (1.0 - fr) / PI * radiance * ndl;
}

// Every Blender lamp on one point of a moving object.
vec3 lamps(vec3 albedo)
{
    float rough = clamp(texture(texture3, fragTexCoord).g, 0.3, 1.0);
    float metal = texture(texture1, fragTexCoord).r;
    vec3 n = surface_normal();
    vec3 v = normalize(viewPos - fragPosition);
    vec3 f0 = mix(vec3(0.04), albedo, metal);
    vec3 color = vec3(0.0);
    for (int i = 0; i < lightCount; i++) {
        vec3 diff, spec;
        one_light(i, n, v, f0, rough, diff, spec);
        color += albedo * (1.0 - metal * 0.45) * diff * PI * 0.22 + spec * 0.5;
    }
    return color * 4.0 / float(max(lightCount, 4));
}

// The gun rides with the eye, so its light does too and never flickers.
float held()
{
    vec3 n = normalize(mat3(matView) * normalize(fragNormal));
    return 0.22 + 0.62 * max(dot(n, normalize(vec3(-0.35, 0.8, 0.5))), 0.0);
}

void main()
{
    vec3 albedo = pow(texture(texture0, fragTexCoord).rgb, vec3(2.2)) * colDiffuse.rgb;
    vec3 color;
    if (baked == 1) {
        color = albedo * pow(texture(lightmap, fragTexCoord2).rgb, vec3(2.2)) * LIGHT_RANGE;
    } else if (baked == 2) {
        color = albedo * held();
    } else {
        color = lamps(albedo);
    }
    finalColor = vec4(pow(clamp(color, 0.0, 1.0), vec3(1.0 / 2.2)), 1.0);
}
