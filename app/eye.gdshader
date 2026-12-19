shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D markings : source_color, filter_linear_mipmap, repeat_disable;

void fragment() {
	float x = UV.x-.5;
	float z = 1.-UV.y;
	float u = (abs(x)-.052)/.0162;
	float v = (z-.72+.002*u)/.011;
	vec2 p = vec2(444.+sign(x)*u*29.,(x<0.?48.:128.)-v*21.);
	vec3 iris = texture(markings,(p+.5)/512.).rgb;
	// Preserve the separate photographed catchlights and the dark pupil.
	vec3 base = mix(COLOR.rgb,iris,.94);
	float radius = length(vec2(u*1.37,v));
	float ring = smoothstep(.42,.67,radius)*(1.-smoothstep(.73,1.,radius));
	base += vec3(.026,.012,.005)*ring*(1.-smoothstep(-.4,.7,v));
	vec3 r = reflect(-VIEW,NORMAL);
	vec2 delta = (r.xy-vec2(-.15,.26))*vec2(13.,19.);
	ALBEDO = base*.72;
	EMISSION = base*.56 + vec3(.08,.09,.11)*exp(-dot(delta,delta));
	ROUGHNESS = .31;
}
