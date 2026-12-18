shader_type spatial;
render_mode cull_disabled, specular_disabled;

// The curved surface carries the painted iris, lid shadow and tear ducts.
// Reflect a soft sky and window rather than a pinpoint directional light.
void fragment() {
	vec3 r = reflect(-VIEW, NORMAL);
	float sky = smoothstep(0.01, 0.36, r.y) * (1.0 - smoothstep(0.5, 0.86, r.y));
	vec2 delta = (r.xy - vec2(-0.15,0.26)) * vec2(7.0,16.0);
	float highlight = exp(-dot(delta,delta));
	vec3 iris = pow(COLOR.rgb,vec3(0.77));
	ALBEDO = iris * 0.72;
	ROUGHNESS = 0.35;
	EMISSION = iris * 0.46 + vec3(0.067,0.089,0.128)*sky + vec3(.39,.45,.52)*highlight;
}
