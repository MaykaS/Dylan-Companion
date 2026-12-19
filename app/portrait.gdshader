shader_type spatial;
render_mode cull_disabled;
#include "res://fur.gdshaderinc"

uniform sampler2D markings : source_color, filter_linear_mipmap, repeat_disable;
uniform int region = 0;

vec3 swatch(vec2 pixel) {
	return texture(markings, (pixel + 0.5) / 512.0).rgb;
}

void fragment() {
	// Bind-space metres encoded at export, prior to any bone deformation.
	float x = UV.x - 0.5;
	float z = 1.0 - UV.y;
	float depth = UV2.x;
	float side = sign(x);
	vec3 base = COLOR.rgb;
	float amount = 0.0;
	vec3 dye = base;
	ROUGHNESS = 0.87;
	SPECULAR = 0.14;
	if (region == 0) {
		// Independent landmarks at the brow and at the end of the snout.
		float snout = smoothstep(0.46,0.57,depth);
		float px = x*mix(2010.,1910.,snout) - snout*8.;
		float py = 130. + x*90. + (0.72-z)*mix(1440.,2050.,snout)+snout*35.;
		vec2 p = vec2(192.+px,py);
		amount = smoothstep(.348,.433,depth)*smoothstep(.605,.653,z);
		amount *= 1.-smoothstep(139.,183.,abs(px));
		amount *= smoothstep(6.,44.,py)*(1.-smoothstep(328.,352.,py));
		dye = swatch(clamp(p,vec2(1.),vec2(381.,349.)));
		// At the bridge, the nose occludes part of the reference. Sample
		// the adjacent short fur instead of stretching the nose over it.
		float occlusion=length((p-vec2(184.,257.))/vec2(78.,66.));
		float fill=1.-smoothstep(1.0,1.17,occlusion);
		// Soften the seam between the nose leather and short white hair.
		float edge = length(vec2(x/.036,(z-.675)/.029));
		float shadow = (1.-smoothstep(.88,1.34,edge))*smoothstep(.53,.564,depth);
		dye=mix(dye,base*(.85-.21*shadow),fill);
		// Transition into the dark short fur along the lips.
		float lip = smoothstep(.49,.55,depth)*(1.-smoothstep(.617,.656,z));
		dye *= 1.-.55*lip;
		amount = max(amount,lip);
		amount*=.91;
	} else if (region == 1) {
		vec2 p = vec2(82.+x*2150.,72.+(.674-z)*2340.);
		dye = swatch(clamp(p,vec2(2.),vec2(161.,141.))+vec2(0,360));
		dye *= .72;
		amount = .95*smoothstep(.565,.586,depth);
		ROUGHNESS = .54;
		SPECULAR = .14;
	} else if (region == 2) {
		float down=clamp((.765-z)/.163,0.,1.);
		float across = clamp(.5+(abs(x)-.137)*7.+(depth-.355)*5.,0.,1.);
		dye = swatch(vec2(202.,362.)+140.*vec2(across,down));
		amount=.38;
	} else {
		float u = (abs(x)-.052)/.0162;
		float v = (z-.72+.002*u)/.011;
		vec2 p = vec2(444.+side*u*29.,(x<0.?48.:128.)-clamp(v*21.,-30.,30.));
		dye = swatch(p)*(1.-.78*smoothstep(.6,1.,v));
		amount = .86;
		SPECULAR = .05;
	}
	// Cross the two directions to avoid bands on rounded wrists.
	float relief = .5*(coat_light(vec2(UV.x+.56*depth,z))+
		coat_light(vec2(depth-.65*UV.x,z)));
	float undercoat = region == 0 ? smoothstep(.04,.13,z)*(1.-smoothstep(.58,.71,z)) : 0.;
	ALBEDO = mix(base,dye,amount)*mix(1.,relief,undercoat);
}
