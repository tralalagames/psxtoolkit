shader_type spatial;
render_mode diffuse_lambert, specular_disabled;

uniform vec4 tint : source_color = vec4(0.6, 0.65, 0.7, 1.0);
uniform sampler2D albedo_texture : source_color, filter_nearest, repeat_enable;
uniform bool use_texture = false;
uniform bool vertex_snap = true;
uniform vec2 snap_resolution = vec2(320.0, 240.0);
uniform float color_levels : hint_range(2.0, 64.0) = 32.0;

void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (vertex_snap && clip.w > 0.001) {
		vec2 grid = max(snap_resolution * 0.5, vec2(1.0));
		clip.xy = floor((clip.xy / clip.w) * grid + 0.5) / grid * clip.w;
	}
	POSITION = clip;
}

void fragment() {
	vec3 base = tint.rgb;
	if (use_texture) {
		base *= texture(albedo_texture, UV).rgb;
	}
	ALBEDO = floor(base * (color_levels - 1.0) + 0.5) / (color_levels - 1.0);
	ROUGHNESS = 1.0;
}
