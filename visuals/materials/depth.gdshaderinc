// Ekranın bir noktasında, arkada duran katı yüzeyin göze göre yeri. `depth` derinlik dokusundan okunur. Vulkan bilmeyen
// eski kartların çizicisi derinliği başka aralıkta tutar.
vec3 solid_at(vec2 screen, float depth, mat4 unproject) {
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 view = unproject * vec4(vec3(screen, depth) * 2.0 - 1.0, 1.0);
#else
	vec4 view = unproject * vec4(screen * 2.0 - 1.0, depth, 1.0);
#endif
	return view.xyz / view.w;
}
