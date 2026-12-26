shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D street : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float night : hint_range(0.,1.) = 0.0;
uniform float map_height = 10.8;
uniform float tilt_sin = .71934;
varying vec3 world;
void vertex() {
    world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}
float hash21(vec2 p) {
    vec3 s = fract(p.xyx * vec3(.1031,.1030,.0973));
    s += dot(s, s.yzx + 33.33);
    return fract((s.x+s.y)*s.z);
}
float noise_at(vec2 p) {
    vec2 i=floor(p);
    vec2 f=fract(p);
    f=f*f*(3.0-2.0*f);
    return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),f.x),
               mix(hash21(i+vec2(0.,1.)),hash21(i+vec2(1.,1.)),f.x),f.y);
}
void fragment() {
    vec2 p=world.xz;
    float fine=noise_at(p*vec2(8.5,35.));
    float low=noise_at(p*vec2(.81,1.74));
    float film=low*.53+noise_at(p*vec2(2.26,5.31))*.32+fine*.15;
    float mask=smoothstep(.49,.64,film);
    // Reflect the shop plane in a thin film. At zoom edges fade to dry asphalt.
    vec2 sample_at=SCREEN_UV;
    sample_at.y-=2.*(world.z-1.27)*tilt_sin/map_height;
    sample_at+=vec2(.009*(fine-.5),.023*(fine-.5)+.042*(low-.5))*10.8/map_height;
    float border=smoothstep(0.,.095,sample_at.y)*smoothstep(.0,.065,1.-sample_at.y);
    float shore=smoothstep(5.34,5.55,p.y)*(1.-smoothstep(7.12,7.27,p.y));
    ALBEDO=textureLod(street,clamp(sample_at,vec2(.001),vec2(.999)),1.6+fine*1.35).rgb*vec3(.77,.81,.86);
    ALPHA=mask*border*shore*mix(.145,.46,night);
}
