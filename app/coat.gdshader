shader_type spatial;
render_mode cull_disabled, diffuse_burley;

#include "res://fur.gdshaderinc"

// Filter sub-strands when a lock occupies only a pixel or two.
// Constant-UV whiskers, short hairs and the tail bypass the lock texture.
void fragment() {
	float along = 1.0 - UV.y;
	float across = UV.x + 0.025 * sin(along * 8.0);
	float width = fwidth(across);
	float variation = 1.0;
	if (width > 0.00001) {
		float weight = 1.0 - smoothstep(0.06, 0.42, width);
		float ridges = sin(across * 17.0) + 0.56 * sin(across * 31.0 + 1.3);
		variation = 0.96 + 0.05 * along + weight * 0.085 * ridges;
	}
	float detail = coat_light(vec2(UV2.x,1.-UV2.y));
	if (UV2.x >= 0.) {
		variation *= detail;
	}
	ALBEDO = COLOR.rgb * variation;
	SPECULAR = UV2.x < 0. ? .5 : .12;
	ROUGHNESS = 0.89;
}
