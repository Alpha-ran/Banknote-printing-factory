shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 tint : source_color = vec4(0.2,0.3,0.3,1.0);
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float substrate = 0.0; // painted casting, steel, concrete, masonry, copper, timber
uniform vec3 half_box = vec3(0.0);
varying vec3 wp;
varying vec3 wn;
varying vec3 face_pos;
varying vec3 meters;
varying vec3 face_n;
varying vec3 local_p;
varying mat3 frame;
void vertex(){
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	frame = mat3(normalize(MODEL_MATRIX[0].xyz),normalize(MODEL_MATRIX[1].xyz),normalize(MODEL_MATRIX[2].xyz));
	wn = normalize(frame*NORMAL);
	vec3 scale = vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
	meters = half_box * scale;
	face_pos = VERTEX * scale;
	face_n = NORMAL;
	local_p = (MODEL_MATRIX[3].xyz * 0.24) + face_pos;
}
float field(vec2 pos){ return texture(grain,pos).r; }
float spot(vec2 p,vec2 center,vec2 radii,float warp){
	return 1.0-smoothstep(0.56,1.0,length((p-center)/radii)+warp);
}
void fragment(){
	vec3 n = normalize(wn);
	vec3 p = local_p;
	vec3 an = abs(face_n);
	vec2 st = an.y>0.58?p.xz:(an.x>0.58?p.zy:p.xy);
	if(substrate>1.5 && substrate<3.5){st=substrate<2.5?wp.xz:vec2(wp.x+wp.z,wp.y);}
	float cloud = field(st*0.29);
	float grainy = field(st*2.34);
	float fine = field(st*6.13);
	float lines = field(st*vec2(0.48,11.7));
	float stain = field(st*vec2(1.23,0.17));
	float blotch = clamp(cloud*0.58+grainy*0.30+fine*0.12,0.0,1.0);
	float edge = 0.0;
	float polish = 0.0;
	if(half_box.x>0.0){
		vec3 dist = meters-abs(face_pos)+an*10.0;
		float d = min(min(dist.x,dist.y),dist.z);
		edge = 1.0-smoothstep(0.001,0.048,d);
		polish = 1.0-smoothstep(0.001,0.014,d);
		vec3 bevel = (1.0-smoothstep(vec3(0.0),vec3(0.019),dist))*sign(face_pos);
		n=normalize(n+frame*bevel*0.61);
	}
	vec3 base = tint.rgb;
	float metal = 0.0;
	float rough = 0.8;
	float grime = smoothstep(0.46,0.73,stain*0.38+blotch*0.62);
	if(substrate<1.5 || (substrate>3.5 && substrate<4.5)){
		float chip = smoothstep(0.59,0.72,blotch*0.45+grainy*0.31+fine*0.24+edge*0.25);
		float scratch = smoothstep(0.67,0.79,lines)*smoothstep(0.43,0.65,cloud);
		float exposed = clamp(chip+scratch+polish*0.64,0.0,1.0);
		if(substrate>0.5){exposed=1.0;}
		vec3 alloy = substrate>3.5?vec3(0.62,0.355,0.165):vec3(0.48,0.525,0.54);
		alloy*=0.66+0.39*lines+0.31*polish;
		float rust = smoothstep(0.565,0.72,blotch+stain*0.15+0.055*edge-0.06);
		base = mix(base*0.79,alloy,exposed);
		base = mix(base,vec3(0.27,0.112,0.048)*(0.72+grainy),rust*0.94);
		base *= clamp(0.85+0.45*grainy-0.49*grime,0.26,1.21);
		rough=clamp(0.53+rust*0.36+0.27*(cloud-0.5)-exposed*0.27+0.14*grime,0.17,0.95);
		metal=mix(0.1,0.84,exposed)*(1.0-rust);
	} else if(substrate<3.5){
		bool floor_face = substrate<2.5;
		float erosion = smoothstep(0.47,0.72,blotch+0.12*grainy);
		base = mix(base*0.70,vec3(0.32,0.30,0.26),erosion*0.85);
		base *= clamp(0.60+0.68*grainy+0.58*(fine-0.5)-0.39*grime,0.26,1.34);
		if(floor_face){
			vec2 grid=abs(fract(wp.xz)-0.5);
			float joint = smoothstep(0.478,0.497,max(grid.x,grid.y));
			float warp = (cloud-0.5)*0.81+(fine-0.5)*0.35;
			float oil = max(spot(wp.xz,vec2(-2.89,-0.15),vec2(1.07,0.74),warp),spot(wp.xz,vec2(2.20,-0.38),vec2(0.91,0.68),warp));
			oil=max(oil,spot(wp.xz,vec2(-4.95,0.25),vec2(0.76,0.67),warp));
			base *= (1.0-0.5*joint)*(1.0-0.64*oil)*smoothstep(0.0,0.65,min(6.2-abs(wp.x),4.2-abs(wp.z)));
			rough=clamp(0.87-0.56*oil-0.24*cloud,0.19,0.95);
		}else{
			base *= 0.72+0.38*smoothstep(0.0,1.9,wp.y)-0.45*smoothstep(0.54,0.73,stain);
			rough=0.89;
		}
	} else {
		base *= 0.52+0.65*lines+0.17*cloud;
		rough=0.85;
	}
	float bump = substrate>1.5 && substrate<3.5?0.27:0.11;
	n=normalize(n+vec3(fine-0.5,grainy-0.5,lines-0.5)*bump);
	NORMAL=normalize(mat3(VIEW_MATRIX)*n);
	vec3 reflected=reflect(-normalize(mat3(INV_VIEW_MATRIX)*VIEW),n);
	float softbox = pow(max(0.0,dot(reflected,normalize(vec3(0.05,0.76,-0.67)))),14.0);
	float strip = exp(-abs(reflected.y-0.69)*18.0);
	EMISSION = vec3(0.68,0.81,0.83)*metal*(0.05+0.23*softbox+0.17*strip)*(1.0-rough);
	ALBEDO=base;
	METALLIC=metal;
	ROUGHNESS=rough;
	SPECULAR=0.48;
}
