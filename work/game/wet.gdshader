shader_type spatial;
uniform sampler2D mirror_tex : source_color,filter_linear,repeat_disable;
uniform sampler2D terrain : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D normal_tex : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rough_tex : filter_linear_mipmap,repeat_enable;
uniform bool road=false;
uniform bool river=false;
uniform float station_zero=9522.;
uniform sampler2D sod : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D sod_normal : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec4 scout_a;
uniform vec4 scout_b;
// Contact beneath the chassis and tyres, plus paired beams on the wet lane.
vec2 underbody(vec2 p, vec4 car){
 vec2 v=p-car.xy;
 if(dot(v,v)>256.)return vec2(1.,0.);
 vec2 local=vec2(abs(v.x*car.z-v.y*car.w),-dot(v,car.wz));
 vec2 footprint=max(abs(local)-vec2(.58,1.56),vec2(0.));
 float occlusion=.55*(1.-smoothstep(.0,1.05,length(footprint)));
 vec2 wheel=(abs(local)-vec2(1.024,1.36))*vec2(1.,.69);
 occlusion+=.62*(1.-smoothstep(.08,.42,length(wheel)));
 float range=local.y-2.;
 float beam=smoothstep(.2,2.5,range)*(1.-smoothstep(2.8,12.6,range));
 float lateral=abs(local.x-.79);
 beam*=1.-smoothstep(.0,max(.2,.65+.25*range),lateral);
 return vec2(max(.105,1.-occlusion),beam);
}
uniform sampler2D asphalt : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D asphalt_normal : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D asphalt_rough : filter_linear_mipmap,repeat_enable;
uniform sampler2D verge : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D verge_normal : hint_normal,filter_linear_mipmap,repeat_enable;
uniform float tiling=4.0;
varying vec3 world;
void vertex(){world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float rand2(vec2 p){vec3 p3=fract(vec3(p.xyx)*.1031);p3+=dot(p3,p3.yzx+33.33);return fract((p3.x+p3.y)*p3.z);}
float noise(vec2 p){vec2 f=fract(p),i=floor(p); f=f*f*(3.-2.*f);return mix(mix(rand2(i),rand2(i+vec2(1.,0.)),f.x),mix(rand2(i+vec2(0.,1.)),rand2(i+1.),f.x),f.y);}
void fragment(){
 vec2 p=world.xz;vec2 uv=p/tiling;
 vec3 soil=texture(terrain,uv).rgb;
 vec3 n=texture(normal_tex,uv).rgb;
 float r=texture(rough_tex,uv).r;
 float pool=noise(p*.49);
 float grain=noise(p*5.);
 float depth=.56*pool+.26*noise(p*1.2)+.12*grain+.06*noise(p*14.)-.15*r;
 float tracks=0.;
 float bank=0.;
 float paving=0.;
 if (road) {
  float dx=UV.x;
  float dist=station_zero-p.y;
  float x=abs(dx);
  float west=abs(dx-UV2.x);
  float east=abs(dx-UV2.y);
  float join=abs(dx-UV.y);
  float yard=max(max(abs(p.x)-41.,dist-31.),-dist-46.);
  float link=COLOR.b*16.;
  float boundary=min(min(x-4.85,yard),min(west,east)-3.62);
  if(link>.15)boundary=min(boundary,join-link);
  float err=.31*(grain-.5)+.78*(pool-.5)+.29*(r-.5);
  float margin=boundary+err;
  float grass=max(smoothstep(.74,1.93,margin),smoothstep(46.,50.,-dist));
  bank=grass;
  float west_tar=COLOR.r>.5 ? west-3.62:500.;
  float east_tar=COLOR.g>.5 ? east-3.62:500.;
  float tarmac=min(min(x-4.85,yard),min(west_tar,east_tar));
  paving=1.-smoothstep(-.13,.14,tarmac+.56*err);
  float patchiness=noise(p*.13);
  vec2 tar_uv=vec2(dx,p.y)/4.17;
  soil=mix(soil,texture(asphalt,tar_uv).rgb,paving);
  n=mix(n,texture(asphalt_normal,tar_uv).rgb,paving);
  r=mix(r,texture(asphalt_rough,tar_uv).r,paving);
  // Alternating cut hay, wet stubble, plough lines and pasture.
  vec2 field=mat2(vec2(.965,.262),vec2(-.262,.965))*p;
  float strip=floor((field.y+noise(p*.019)*4.)/117.);
  float crop=rand2(vec2(strip,floor((field.x+7.)/158.)));
  vec2 axis=field;
  if(crop>.62)axis=vec2(-field.y,field.x);
  float ridge=.5+.5*cos(axis.x*8.+noise(p*.15)*2.);
  vec2 farm_uv=axis/6.;
  vec3 grass_color=texture(verge,farm_uv).rgb;
  vec3 stubble=texture(sod,farm_uv*1.3).rgb;
  float till=smoothstep(.48,.68,crop);
  vec3 farmland=mix(grass_color*vec3(.79,.94,.65),stubble*vec3(1.07,.914,.69),till);
  float lum=dot(farmland,vec3(.28,.59,.13));
  vec3 fallow=vec3(1.26,1.02,.59);
  vec3 meadow=vec3(.54,.83,.35);
  farmland=mix(farmland,lum*mix(meadow,fallow,smoothstep(.41,.9,crop)),.78);
  farmland*=.83+.34*noise(p*.027)+.24*ridge*till;
  farmland*=mix(vec3(.92,1.06,.9),vec3(1.16,1.02,.94),crop);
  soil=mix(soil,farmland,grass);
  n=mix(n,mix(texture(verge_normal,farm_uv).rgb,texture(sod_normal,farm_uv).rgb,till),grass);
  soil*=.83+.38*patchiness;
  // Edge paint is omitted across farm entrances and joining lanes.
  float aa=max(.006,fwidth(dx)*.5);
  float dash=abs(mod(p.y,11.)-5.5);
  float fade=max(.05,fwidth(p.y)*.58);
  float stripe=(1.-smoothstep(.075-aa,.075+aa,x))*(1.-smoothstep(1.65-fade,1.65+fade,dash));
  float edgeline=1.-smoothstep(.064-aa,.064+aa,abs(x-4.18));
  float intact=smoothstep(.24,.74,.61*grain+.39*pool+.79*(r-.45));
  float paint=paving*intact*(1.-smoothstep(.07,.22,aa))*smoothstep(34.,47.,dist);
  float exit_side=(dx<0.?abs(UV2.x):abs(UV2.y));
  float cut=smoothstep(.05,.68,exit_side)*(1.-smoothstep(7.8,12.5,exit_side));
  if(link>.15)cut=max(cut,1.-smoothstep(link+.8,link+4.,join));
  soil=mix(soil,vec3(.58,.54,.42),max(stripe,edgeline*(1.-cut))*paint);
  float axle=x-2.25;
  if(min(west,east)<x)axle=min(west,east);
  if(link>.1 && join<min(min(west,east),x))axle=join*3.3/link;
  float offset=abs(axle)-1.024+.28*(noise(vec2(sign(dx),p.y*.045))-.5);
  float groove=abs(offset)+.13*err;
  float wear=(1.-smoothstep(.13,.63,groove))*smoothstep(27.,38.,dist);
  tracks=(1.-smoothstep(.13,.255,groove))*wear;
  float rim=(1.-smoothstep(.015,.15,abs(groove-.278)))*(1.-paving)*wear;
  float phase=6.8*p.y-3.7*abs(offset);
  float detail=1.-smoothstep(.16,.59,fwidth(phase));
  float tread=tracks*detail*smoothstep(-.3,.35,cos(6.2831853*phase))*(1.-paving);
  soil*=1.-.16*wear-.17*tracks-.22*tread+.34*rim;
  n.xy=mix(n.xy,vec2(.5),wear*.47);
  n.x-=sign(dx*axle*offset)*.19*rim;
  n.y+=.09*tread;
  r=clamp(r+.13*bank-.21*wear-.08*tread,0.,1.);
  float a=p.x+1.41*sin(.39*p.y+.27*p.x)+.33*cos(1.57*p.y+.83*p.x);
  float b=p.y+1.08*sin(.61*p.x-.31*p.y)+.27*cos(1.46*p.x-.95*p.y);
  float level=.84*sin(.69*a+.36*b)+.63*sin(1.06*a-.57*b)+.46*cos(.51*a+.83*b)+.24*sin(2.3*a+1.17*b);
  level+=.42*cos(p.x*.124+p.y*.182)+.22*sin(.082*p.y-.053*p.x);
  depth=.442+.158*(level-1.02-.79*grass)+.043*(grain-.5)+.036*(pool-.5);
  depth-=smoothstep(64.,156.,distance(p,CAMERA_POSITION_WORLD.xz))*.11;
  soil*=1.+grass*.26;
 }
 float water=smoothstep(.448,.50,depth);
 if(river){water=1.;soil=vec3(.065,.16,.17);}
 vec2 q=p*2.1; vec2 cell=floor(q); vec2 dv=fract(q)-.5;
 float age=fract(TIME*1.22+rand2(cell));
 float d=length(dv);
 vec2 rings=sin(80.*(d-age*.53))*dv*(1.-smoothstep(.0,.14,abs(d-age*.53)))*(1.-age);
 vec2 warp=(n.xy-.5)*.013+vec2(noise(p*7.+TIME),noise(p*5.-TIME))*.0015+.024*rings;
 vec2 screen=vec2(SCREEN_UV.x,1.-SCREEN_UV.y);
 vec3 refl=texture(mirror_tex,clamp(screen+warp,vec2(.001),vec2(.999))).rgb;
 float f=pow(1.-max(0.,dot(VIEW,NORMAL)),3.);
 ALBEDO=soil*mix(.6,.07,water);
 NORMAL_MAP=mix(n,vec3(.5+rings*.13,1.),water);
 NORMAL_MAP_DEPTH=.91;
 ROUGHNESS=mix(.22+r*.42,.07,water);
 SPECULAR=.32-.24*water;
 float sheen=road ? .036+.037*paving+(.054-.102*paving)*tracks-.025*bank : .024;
 float strength=road ? .78-.44*bank : 1.;
 EMISSION=(sheen+water*strength*(.39+f*.55))*refl;
 if(river){
  // The mirrored camera tracks the road plane. Attenuate its contribution
  // on the lower river, especially at aerial angles where the bed is visible.
  vec2 flow=p*vec2(.59,2.8)+vec2(-.77,.14)*TIME;
  vec2 ripple=vec2(noise(flow),noise(flow*2.1+37.))-.5;
  vec3 lake=texture(mirror_tex,clamp(screen+warp+ripple*.018,vec2(.001),vec2(.999))).rgb;
  ALBEDO=vec3(.028,.077,.082)*(.76+.4*pool);
  EMISSION=vec3(.008,.023,.028)+lake*(.045+.38*f);
  ROUGHNESS=.23;
  SPECULAR=.27;
  NORMAL_MAP=vec3(.5+ripple*.13+rings*.06,1.);
 }
 if(road){
  vec2 a=underbody(p,scout_a);
  vec2 b=underbody(p,scout_b);
  float shade=min(a.x,b.x);
  ALBEDO*=shade;
  EMISSION*=mix(shade,1.,.64*water);
  EMISSION+=vec3(1.,.86,.63)*(.12+soil*.85)*(a.y+b.y)*(.83-.43*water);
 }
}

