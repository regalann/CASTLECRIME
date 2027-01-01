shader_type spatial;
// Fenerin uzaktan seçilen haresi: kameraya döner, yakında ve duvarın dibinde erir.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, fog_disabled;

#include "res://visuals/materials/depth.gdshaderinc"
#include "res://visuals/materials/native.gdshaderinc"

uniform sampler2D depth_texture : hint_depth_texture, filter_nearest;
uniform vec4 tint : source_color = vec4(1.0, 0.66, 0.30, 0.55);
const float NEAR = 0.4;      // m, oyuncunun burnunun dibinde ekranı ağartmasın
const float FAR = 1.4;       // m
const float TOUCH = 0.3;     // m, duvara girince kenarı kesilmesin

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	float away = length(UV - 0.5) * 2.0;
	float glow = away < 0.10 ? mix(1.0, 0.55, away / 0.10) : away < 0.35 ? mix(0.55, 0.14, (away - 0.10) / 0.25) : mix(0.14, 0.0, clamp((away - 0.35) / 0.65, 0.0, 1.0));
	float wall = solid_at(SCREEN_UV, texture(depth_texture, SCREEN_UV).r, INV_PROJECTION_MATRIX).z;
	glow *= smoothstep(NEAR, FAR, length(VERTEX)) * clamp((VERTEX.z - wall) / TOUCH, 0.0, 1.0);
	ALBEDO = added(tint.rgb * glow * tint.a);
}
