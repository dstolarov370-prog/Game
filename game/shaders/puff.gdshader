shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

instance uniform vec4 tint : source_color = vec4(1.);
instance uniform float progress = 0.;
instance uniform float spin = 0.;
instance uniform int kind = 0;

float hash(vec2 v) {
	vec3 p = fract(v.xyx * .1031);
	p += dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
float grain(vec2 p) {
	vec2 f = fract(p);
	f = f*f*(3.-2.*f);
	vec2 i = floor(p);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
		mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void fragment(){
	vec2 p = UV*2.-1.;
	float angle = atan(p.y,p.x)+spin;
	float d = length(p);
	float v = 1.-progress;
	vec3 col = tint.rgb;
	float opacity = 0.;
	if(kind==1) {
		// Muzzle flash with radial gas jets.
		float spur = max(.0,cos(angle*5.+.4*sin(17.*angle)));
		float cloud = grain(p*7.3+spin);
		float shape = .26+.61*pow(spur,9.)*cloud;
		opacity = v*(.38*pow(max(0.,1.-d),2.)+1.-smoothstep(.0,shape,d));
		col = mix(vec3(9.,4.1,.63),vec3(17.,14.,6.),1.-smoothstep(0.,.12,d));
	} else if(kind==2) {
		// Powder-dark centre, ragged fractured rim.
		float edge = .44+.13*sin(7.*angle)+grain(p*12.)*.39;
		float r = d/edge;
		col *= .13 + smoothstep(.23,.62,r)*1.4;
		opacity = (1.-smoothstep(.58,1.,r)) * smoothstep(.0,.13,v);
	} else {
		vec2 q = p*2.8 + vec2(spin,progress);
		float n = grain(q)*.49+grain(q*2.1)*.33+grain(q*5.13)*.18;
		opacity = (1.-smoothstep(.03,.95,d)) * smoothstep(.14,.79,n) * v*v;
	}
	ALBEDO = col;
	ALPHA = clamp(opacity*tint.a,0.,1.);
}
