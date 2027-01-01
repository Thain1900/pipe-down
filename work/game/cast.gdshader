shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D detail_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform int kind;
instance uniform vec3 reload_offset = vec3(0.0);
instance uniform float reload_roll = 0.0;
varying vec3 p;
varying vec3 n;
varying mat3 local_view;
void vertex(){
 p=VERTEX;
 // The two viewmodel arms share a mesh. Anchor the sleeve below the frame
 // while the gloved support hand follows the moving magazine.
 if (reload_roll>0.0 && (p.z<-.196 || p.x<-.128)){
  float wrist=smoothstep(-.48,-.16,p.y);
  VERTEX+=mix(vec3(.09,-.73,.17)*reload_roll,reload_offset,wrist);
 }
 n=NORMAL;
 local_view=mat3(MODELVIEW_MATRIX);
}
void fragment(){
 vec3 rgb=pow(clamp(COLOR.rgb,vec3(0.),vec3(1.)),vec3(2.2));
 vec3 norm=normalize(n);
 vec3 weight=pow(abs(norm),vec3(6.));
 weight/=max(.00001,dot(weight,vec3(1.)));
 vec3 uv=p*(kind==0?1.34:(kind==1?1.54:1.92));
 vec4 x=texture(detail_map,uv.zy);
 vec4 y=texture(detail_map,uv.xz);
 vec4 z=texture(detail_map,uv.xy);
 vec4 info=x*weight.x+y*weight.y+z*weight.z;
 vec3 perturb=(vec3(0.,x.b-.5,x.g-.5)*weight.x+vec3(y.g-.5,0.,y.b-.5)*weight.y+vec3(z.g-.5,z.b-.5,0.)*weight.z);
 float wet=clamp(info.a,0.,1.);
 ALBEDO=rgb;
 ROUGHNESS=.53;
 if(kind==0){
  NORMAL=normalize(NORMAL+local_view*perturb*.77);
  ALBEDO=rgb*max(.24,1.+(info.r-.61)*1.38);
  ROUGHNESS=.30+wet*.36;
  float rim=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);
  EMISSION=rgb*(vec3(.14,.07,.047)*rim+.085);
  BACKLIGHT=rgb*.32;
  SPECULAR=.37;
 }else if(kind<=3){
  NORMAL=normalize(NORMAL+local_view*perturb*(kind==1?.95:1.3));
  ALBEDO=rgb*max(.24,1.+(info.r-.56)*2.35);
  ROUGHNESS=.14+wet*(kind==1?.77:.66);
  EMISSION=rgb*.139;
  if(kind==1 || kind==2){
   vec3 off=uv*.28+vec3(.46,.25,.8);
   float wear=dot(weight,vec3(texture(detail_map,off.zy).r,texture(detail_map,off.xz).r,texture(detail_map,off.xy).r));
   ALBEDO*=.64+.54*wear;
   ALBEDO=mix(ALBEDO,vec3(.138,.091,.047),smoothstep(.63,.81,wear)*.54);
   ROUGHNESS=clamp(ROUGHNESS+.04,0.,1.);
  }
  if(kind==3){
   METALLIC=.55;
   ALBEDO+=max(info.r-.72,0.)*.38;
  }
 }else if(kind==11 || kind==12){
  vec3 low=p*.87;
  vec3 weights=vec3(texture(detail_map,low.zy).r,texture(detail_map,low.xz).r,texture(detail_map,low.xy).r);
  float wear=dot(weights,weight);
  NORMAL=normalize(NORMAL+local_view*perturb*.83);
  ALBEDO=rgb*clamp(1.+(info.r-.55)*1.85,.52,1.55)*(.62+wear*.71);
  ROUGHNESS=.46+wet*.42;
  SPECULAR=.31;
  if(kind==11){
   float pattern=sin(p.x*49.+sin(p.z*113.+p.y*46.)*1.15)+sin(p.y*58.+p.z*33.)*.88+sin(p.z*67.+p.x*30.)*.72;
   pattern+=sin(dot(p,vec3(143.,77.,97.)))*.36+sin(dot(p,vec3(-173.,154.,43.)))*.27;
   pattern+=(wear-.5)*1.15;
   ALBEDO*=.61+.39*smoothstep(-.62,-.46,pattern);
   ALBEDO=mix(ALBEDO,ALBEDO*vec3(1.61,1.41,1.13)+.027,smoothstep(1.02,1.21,pattern)*.77);
  }else{
   ALBEDO+=vec3(.064,.043,.023)*smoothstep(.61,.79,wear);
  }
  EMISSION=ALBEDO*.079;
 }else if(kind==4||kind==7){
  ROUGHNESS=kind==4?.143:.176;
  SPECULAR=.64;
  CLEARCOAT=.62;
  CLEARCOAT_ROUGHNESS=.17;
  if(kind==7){METALLIC=.56;EMISSION=rgb*max(0.,norm.y*.51+.29);}
 }else if(kind==10){
  EMISSION=rgb*1.36;
 }else if(kind==5){
  ALBEDO=rgb*(.87+info.r*.21);
  ROUGHNESS=.34;
 }else if(kind==6){
  ROUGHNESS=.78;
  ALBEDO=rgb*info.r*1.6;
 }
}

