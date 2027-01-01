shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D wood : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cement : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D metal : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D patina : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D markings : source_color, filter_linear_mipmap_anisotropic;
instance uniform float variation=0.0;
varying vec3 local_pos;
varying vec3 local_norm;
varying mat3 local_view;
void vertex(){
 local_pos=VERTEX;
 local_norm=NORMAL;
 local_view=mat3(MODELVIEW_MATRIX);
}
void fragment(){
 int id=int(UV2.x+.5);
 vec3 p=local_pos+vec3(.53,.11,.29)*variation;
 vec3 n=normalize(local_norm);
 vec3 axis=abs(n);
 bool side=axis.x>axis.y && axis.x>axis.z;
 bool top=axis.y>axis.z && !side;
 vec2 st=side?p.zy:(top?p.xz:p.xy);
 vec3 base=pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
 vec3 albedo=base;
 float rough=.62;
 float metalness=0.;
 float sheen=0.;
 float occlusion=smoothstep(-.06,.22,local_pos.y);
 vec2 bump=vec2(0.);
 EMISSION=vec3(0.);
 if(id==8){
  albedo=texture(markings,UV).rgb;
  rough=.4;
  EMISSION=albedo*.11;
 }else if(id==5){
  vec3 pane=texture(metal,st*.48).rgb;
  albedo=base*(.38+pane);
  metalness=.49;
  rough=.17;
  sheen=.94;
 }else if(id==6){
  EMISSION=base*1.3;
 }else{
  vec2 detail=st*1.55;
  vec3 grime=texture(patina,detail).rgb;
  if(id==0){
   vec3 rubbed=texture(metal,st*.63).rgb;
   float grain=dot(rubbed,vec3(.333));
   float chip=smoothstep(.21,.41,abs(grime.b-.5)+abs(grime.g-.5));
   float dirt=clamp((.18-grain)*2.1+chip*.69,0.,.93);
   albedo=mix(base*(.71+rubbed*1.4),vec3(.22,.085,.03),dirt*.69);
   albedo=mix(albedo,vec3(.44,.41,.34),chip*.39);
   metalness=.48-.27*dirt;
   rough=.32+grime.r*.23+dirt*.28;
   bump=(grime.bg-.5)*.49;
   sheen=.29;
  }else if(id==1 || id==3){
   vec2 grain_uv=id==1?st*vec2(.61,1.36):st*1.71;
   vec3 fibres=id==1?texture(wood,grain_uv).rgb:texture(bark,grain_uv).rgb;
   albedo=base*(.39+fibres*2.95);
   bump=(texture(wood_normal,grain_uv).rg-.5)*.48;
   rough=.64+grime.r*.18;
  }else if(id==2){
   albedo=base*(.41+texture(cement,st*.79).rgb*1.66);
   bump=(texture(rock_normal,st*.79).rg-.5)*.67;
   rough=.69;
  }else{
   albedo=base*(.79+grime.r*.38);
   bump=(grime.bg-.5)*.31;
   if(id==7){BACKLIGHT=albedo*.41;rough=.5;}
  }
  float rain=clamp(n.y,0.,1.)*(1.-grime.r);
  rough-=rain*.13;
  sheen+=rain*.21;
  albedo*=mix(vec3(1.07,.95,.89),vec3(.91,1.03,1.091),variation);
 }
 vec3 grad=side?vec3(0.,bump.y,bump.x):(top?vec3(bump.x,0.,bump.y):vec3(bump,0.));
 NORMAL=normalize(NORMAL+local_view*grad);
 EMISSION+=albedo*(.067+.038*max(n.y,0.))*mix(.5,1.,occlusion);
 ALBEDO=albedo*mix(.55,1.,occlusion);
 METALLIC=metalness;
 ROUGHNESS=clamp(rough,.16,.97);
 CLEARCOAT=sheen;
 CLEARCOAT_ROUGHNESS=.33;
}
