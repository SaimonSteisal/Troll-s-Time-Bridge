shader_type canvas_item;

uniform vec4 base_color : source_color = vec4(0.2, 0.2, 0.2, 1.0);
uniform sampler2D noise_texture;
uniform vec4 cheese_color : source_color = vec4(0.9, 0.8, 0.1, 0.6);
uniform vec4 grass_color : source_color = vec4(0.1, 0.6, 0.2, 0.5);
uniform float blend_factor : hint_range(0.0, 1.0) = 0.5;

void fragment() {
vec4 noise_val = texture(noise_texture, UV);

float density = noise_val.r;

if (density < 0.1) {
discard;
}

float alpha_smooth = smoothstep(0.1, 0.4, density);

vec3 final_color = mix(grass_color.rgb, cheese_color.rgb, blend_factor);

COLOR = vec4(final_color, alpha_smooth * max(cheese_color.a, grass_color.a));
}
