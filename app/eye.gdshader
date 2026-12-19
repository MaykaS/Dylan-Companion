shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D markings : source_color, filter_linear_mipmap, repeat_disable;

void fragment() {
	float x = UV.x-.5;
	float z = 1.-UV.y;
	float u = (abs(x)-.052)/.0162;
	float v = (z-.72+.002*u)/.011;
	vec2 p = vec2(444.+sign(x)*u*27.,(x<0.?48.:128.)-v*20.);
	vec3 iris = texture(markings,(p+.5)/512.).rgb;
	vec3 base = mix(COLOR.rgb,iris,.83);
	vec3 r = reflect(-VIEW,NORMAL);
	vec2 delta = (r.xy-vec2(-.15,.26))*vec2(8.,16.);
	ALBEDO = base*.62;
	EMISSION = base*.47 + vec3(.10,.12,.15)*exp(-dot(delta,delta));
	ROUGHNESS = .31;
}
