shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform sampler2D sprays : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
varying vec3 crown_normal;

void vertex() {
    vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
    float phase = dot(world.xz, vec2(0.64, 0.43)) + world.y * 1.3;
    float flutter = sin(phase + TIME * 2.4) + 0.34 * sin(phase * 2.7 + TIME * 4.1);
    VERTEX.xz += vec2(0.0016, 0.0009) * flutter * COLOR.a;
    float tint = fract(dot(MODEL_MATRIX[3].xz, vec2(0.271, 0.167)));
    COLOR.rgb *= mix(vec3(0.72, 0.83, 0.86), vec3(1.16, 1.08, 0.87), tint);
    crown_normal = MODELVIEW_NORMAL_MATRIX * NORMAL;
}

void fragment() {
    vec4 texel = texture(sprays, UV, -0.42);
    ALBEDO = texel.rgb * COLOR.rgb;
    ALPHA = texel.a;
    ALPHA_SCISSOR_THRESHOLD = 0.41;
    ROUGHNESS = 0.91;
    // Both sides of a leaf cluster share the outward canopy normal.
    NORMAL = normalize(crown_normal);
    BACKLIGHT = ALBEDO * 0.28;
}
