shader_type spatial;
// Avluda gezinen, yanıp sönen ateş böceği: ortası parlak, çevresi yumuşak bir nokta.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 tint : source_color = vec3(0.85, 1.0, 0.45);
varying float bright;

void vertex() {
	vec3 odd = INSTANCE_CUSTOM.xyz * 6.2831853;
	vec3 wander = vec3(sin(TIME * 0.43 + odd.x) * 1.1, sin(TIME * 0.71 + odd.y) * 0.35, cos(TIME * 0.37 + odd.z) * 1.1);
	bright = pow(max(sin(TIME * (0.8 + INSTANCE_CUSTOM.y * 0.7) + odd.x), 0.0), 2.0);
	VERTEX *= step(0.01, bright);
	mat4 at = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3] + vec4(wander, 0.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * at;
}

void fragment() {
	float away = length(UV - 0.5) * 2.0;
	float halo = pow(max(1.0 - away, 0.0), 2.0);
	ALBEDO = tint * bright * (halo * 0.55 + smoothstep(0.24, 0.12, away) * 1.6);
}
