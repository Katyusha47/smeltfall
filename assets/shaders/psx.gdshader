shader_type spatial;
render_mode vertex_lighting, specular_disabled, cull_back;

uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_enable;
uniform float jitter : hint_range(0.0, 1.0) = 0.5;
uniform float affine : hint_range(0.0, 1.0) = 0.4;

varying vec3 affine_uv;


void vertex() {
	vec4 clip = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	if (clip.w > 0.0) {
		vec2 grid = VIEWPORT_SIZE * 0.5 * mix(1.0, 0.25, jitter);
		clip.xy = floor(clip.xy / clip.w * grid + 0.5) / grid * clip.w;
	}
	POSITION = clip;
	affine_uv = vec3(UV * clip.w, clip.w);
}


void fragment() {
	vec2 uv = mix(UV, affine_uv.xy / affine_uv.z, affine);
	ALBEDO = texture(albedo_tex, uv).rgb * COLOR.rgb;
	ROUGHNESS = 1.0;
}
