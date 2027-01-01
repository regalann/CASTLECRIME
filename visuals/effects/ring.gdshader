shader_type spatial;
// Yere yayılan gürültü halkası. Yarıçap düğümün ölçeğidir.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;

#include "res://visuals/materials/native.gdshaderinc"

instance uniform vec4 tint : source_color = vec4(1.0);
// 0 başladı, 1 bitti.
instance uniform float age = 0.0;

void fragment() {
	float d = length(UV - 0.5) * 2.0;
	float edge = sqrt(age);
	float width = mix(0.22, 0.05, age);
	float ring = smoothstep(edge - width, edge, d) * smoothstep(edge + 0.02, edge, d) * step(d, 1.0);
	ALBEDO = added(tint.rgb * ring * tint.a * (1.0 - age));
}
