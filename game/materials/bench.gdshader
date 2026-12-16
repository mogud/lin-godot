shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
varying vec3 world;

void vertex() {
    world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
    vec2 p = world.xz;
    vec2 cells = abs(fract(p / 1.32 + 0.5) - 0.5) * 1.32 / max(fwidth(p), vec2(0.0001));
    float grid = 1.0 - smoothstep(0.0, 1.0, min(cells.x, cells.y));
    vec2 f = abs(p) - vec2(5.14, 2.81);
    float d = max(0.0, length(max(f, vec2(0))) + min(max(f.x, f.y), 0.0) - 0.66);
    float ao = 1.0 - 0.48 * exp(-d * 3.2) - 0.13 * exp(-d * 0.9);
    vec3 base = mix(vec3(0.22,0.34,0.41),vec3(0.48,0.58,0.61),smoothstep(-10.0,6.0,p.x-p.y));
    ALBEDO = base * ao * (1.0 - 0.095 * grid);
    if (OUTPUT_IS_SRGB) { ALBEDO = sqrt(ALBEDO) * 0.69; }
    ROUGHNESS = 1.0;
}
