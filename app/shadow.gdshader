shader_type spatial;
render_mode unshaded, depth_draw_never;
uniform float density;
void fragment(){
	ALBEDO = vec3(0.009,0.005,0.003);
	ALPHA = density * (1.0 - smoothstep(0.06,0.5,length(UV-0.5)));
}
