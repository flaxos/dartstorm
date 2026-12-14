// Cellular EVA foam dart shader (1.0 Overhaul):
// Soft matte porous foam texture with bright silhouette rim and subtle elemental core glow.
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert_wrap;

uniform vec4 albedo : source_color = vec4(0.1, 0.45, 1.0, 1.0);
uniform float roughness : hint_range(0.0, 1.0) = 0.88;
uniform float emission_energy : hint_range(0.0, 5.0) = 0.55;
uniform sampler2D foam_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D foam_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform bool use_uhd_foam = false;

varying vec3 model_pos;

void vertex() {
	model_pos = VERTEX;
}

void fragment() {
	// Fine porous EVA foam grain
	float cell = sin(model_pos.x * 110.0) * cos(model_pos.y * 110.0) * sin(model_pos.z * 110.0);
	float fresnel = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), 2.2);
	vec3 col = albedo.rgb + vec3(cell * 0.035);
	if (use_uhd_foam) {
		vec2 d_uv = UV * vec2(2.0, 3.0);
		vec3 tex_col = texture(foam_albedo, d_uv).rgb;
		col = clamp(albedo.rgb * mix(vec3(1.0), tex_col * 1.12, 0.65), vec3(0.0), vec3(1.0));
		NORMAL_MAP = texture(foam_normal, d_uv).rgb;
		NORMAL_MAP_DEPTH = 0.45;
	}
	ALBEDO = col;
	ROUGHNESS = roughness;
	EMISSION = albedo.rgb * (emission_energy * (0.65 + fresnel * 0.9));
}
