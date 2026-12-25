shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
varying vec3 p;
void vertex(){ p=VERTEX; }
void fragment(){
	vec3 q = p*vec3(253.,376.,319.);
	float thread = .5+.5*sin(q.x+q.z*.7)*cos(q.y+q.x*.4);
	float wear = .5+.5*sin(q.y*.29+cos(q.x*.22))*sin(q.z*.41+q.x*.32);
	float metal = min(.89, COLOR.a*step(COLOR.a,.9));
	ALBEDO = COLOR.rgb*(.39+.16*thread+.17*wear);
	METALLIC = metal;
	ROUGHNESS = .79-.42*metal-.10*wear+.04*thread;
	SPECULAR = .17;
}
