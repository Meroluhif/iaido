#version 440
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf { mat4 qt_Matrix; float qt_Opacity; float time; float light; float aspect; float fx; };
layout(binding = 1) uniform sampler2D source;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void main() {
    vec2 uv = qt_TexCoord0, o = vec2(0.0);
    // sky breathes, wet ground ripples; hills, trees and the hiker stay still
    float sky = 1.0 - smoothstep(0.30, 0.41, uv.y);
    o.x += sky * (0.0045 * sin(uv.y * 19.0 + time * 0.42) + 0.0025 * sin(uv.y * 47.0 - time * 0.63 + uv.x * 5.0));
    o.y += sky * 0.0022 * sin(uv.x * 9.0 + time * 0.5);
    o *= smoothstep(0.17, 0.34, length((uv - vec2(0.502, 0.31)) * vec2(aspect, 1.0)));   // the sun keeps its shape
    float wet = smoothstep(0.82, 0.90, uv.y);
    o.x += wet * (0.0030 * sin(uv.y * 150.0 + time * 2.1) + 0.0018 * sin(uv.y * 61.0 - time * 1.4));
    o *= fx;
    vec3 c = texture(source, clamp(uv + o, vec2(0.001), vec2(0.999))).rgb;
    // town lights twinkle, traffic runs along the road
    float valley = smoothstep(0.44, 0.49, uv.y) * (1.0 - smoothstep(0.76, 0.80, uv.y));
    float warm = smoothstep(0.18, 0.45, c.r - c.b) * valley * fx;
    float tw = 0.5 + 0.5 * sin(time * (1.2 + 2.0 * hash(floor(uv * vec2(120.0, 68.0)))) + 6.28 * hash(floor(uv * vec2(120.0, 68.0)) + 3.0));
    float flow = pow(0.5 + 0.5 * sin(uv.y * 95.0 - time * 3.2), 4.0);
    c += c * warm * (0.9 * tw + 0.9 * flow);
    // evening grade: near-black theme; light = 1 is full morning
    float lum = dot(c, vec3(0.299, 0.587, 0.114));
    c = mix(vec3(lum), c, mix(0.80, 1.05, light)) * mix(0.50, 1.06, light);
    c += c * warm * 0.7 * (1.0 - light);
    vec2 d = (uv - vec2(0.502, 0.31)) * vec2(aspect, 1.0);
    c += vec3(1.0, 0.50, 0.40) * exp(-length(d) * 5.2) * (0.10 + 0.035 * sin(time * 0.9) + 0.55 * light) * fx;
    vec2 v = uv - 0.5;
    c *= 1.0 - dot(v, v) * mix(1.0, 0.25, light);
    fragColor = vec4(c, 1.0) * qt_Opacity;
}
