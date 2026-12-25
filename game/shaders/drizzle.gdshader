shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float strength = 1.;
varying float opacity;
void vertex(){
	vec3 p = MODEL_MATRIX[3].xyz;
	vec3 span = vec3(14.,8.,14.);
	p += TIME*vec3(1.4,-9.4,.81);
	p = mod(p-CAMERA_POSITION_WORLD+span*.5, span) - span*.5;
	float dist = length(p);
	opacity = strength*(.09+.15*COLOR.r)*smoothstep(.42,1.35,dist)*(1.-smoothstep(4.7,7.,dist));
	vec3 world = CAMERA_POSITION_WORLD+p+INV_VIEW_MATRIX[0].xyz*VERTEX.x+vec3(-.149,1.,-.086)*VERTEX.y;
	POSITION = PROJECTION_MATRIX*VIEW_MATRIX*vec4(world,1.);
}
void fragment(){
	ALBEDO = vec3(.67,.76,.79);
	ALPHA = opacity*(1.-abs(UV.y*2.-1.));
}
