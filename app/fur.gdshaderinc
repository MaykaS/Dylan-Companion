// Shared rest-space shading keeps fine coat detail anchored through skinning.
float strand_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	vec4 h = vec4(0.,1.,157.,158.) + i.x + 157.*i.y;
	h = fract(fract(h*.1031)*(fract(h*.11369)+33.33)*17.17);
	return mix(mix(h.x,h.y,f.x),mix(h.z,h.w,f.x),f.y)-.5;
}

float coat_light(vec2 pos) {
	float scale = max(length(dFdx(pos)),length(dFdy(pos)));
	float bend = strand_noise(pos*vec2(28.,19.));
	pos.x += .003*bend + .001*sin(pos.y*76.+pos.x*41.);
	float clumps = strand_noise(pos*vec2(52.,24.));
	float tufts = strand_noise(pos*vec2(179.,51.));
	float hairs = strand_noise(pos*vec2(702.,112.));
	return 1. + .105*clumps + .14*tufts*(1.-smoothstep(.002,.009,scale))
		+ .24*hairs*(1.-smoothstep(.0006,.003,scale));
}
