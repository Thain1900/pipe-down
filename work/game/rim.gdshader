shader_type spatial;
uniform sampler2D grass : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grass_n : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D earth : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D earth_n : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grit : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 world;
varying float slope;
void vertex(){
 world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 slope=1.0-clamp(NORMAL.y,0.0,1.0);
}
void fragment(){
 vec2 p=world.xz;
 // Keep metres per repeat stable and break up visible repeats in aerial views.
 vec2 a=p*.139;
 vec2 b=vec2(p.x*.81+p.y*.586,p.y*.81-p.x*.586)*.086;
 float swale=.51+.19*sin(p.x*.071+p.y*.024)+.15*cos(p.y*.059-p.x*.036)+.13*sin((p.x+p.y)*.153);
 float shore=1.-smoothstep(14.5,21.+swale*6.,abs(UV.y/.12+210.));
 float path=1.-smoothstep(2.,6.,max(abs(p.x)-320.,-450.-p.y));
 float soil=clamp(shore+smoothstep(.18,.67,slope)+swale*.29+path*.44,0.,1.);
 vec3 fern=mix(texture(grass,a).rgb,texture(grass,b).rgb,.37);
 vec3 turf=mix(fern*vec3(.67,.84,.46),vec3(.54,.76,.38)*dot(fern,vec3(.27,.59,.14)),.59);
 vec3 mud=mix(texture(earth,b*1.27).rgb,texture(grit,a*1.74).rgb,.27);
 vec3 base=mix(turf,mud*vec3(.91,.85,.73),soil);
 ALBEDO=base*(.69+.29*swale)*mix(1.,.55,shore);
 NORMAL_MAP=mix(texture(grass_n,a).rgb,texture(earth_n,b*1.27).rgb,soil);
 NORMAL_MAP_DEPTH=.76;
 ROUGHNESS=mix(.91,.57,shore);
 SPECULAR=.19;
}
