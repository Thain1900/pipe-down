shader_type canvas_item;
render_mode unshaded;
uniform sampler2D feed: hint_screen_texture, repeat_disable, filter_linear;
uniform float strength=0.3;
float grain(vec2 p) {
 vec3 v=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));
 v+=dot(v,v.yzx+33.33);
 return fract((v.x+v.y)*v.z);
}
void fragment(){
 vec2 uv=SCREEN_UV;
 vec2 v=uv-.5;
 float radius=dot(v,v);
 float frame=floor(TIME*48.);
 float row=grain(vec2(floor(uv.y*260.),frame));
 float noise=grain(floor(FRAGCOORD.xy)+frame*7.);
 float tear=smoothstep(.975,1.,row)*strength;
 uv=.5+v*(.96+.078*radius);
 uv.x+=(row-.5)*.00037+tear*.005;
 vec2 shift=(v*radius)*.005;
 vec3 color=texture(feed,uv).rgb;
 color.r=texture(feed,uv+shift).r;
 color.b=texture(feed,uv-shift).b;
 color=mix(color,vec3(dot(color,vec3(.24,.64,.12))),.105);
 color=(color-.43)*1.064+.43;
 color*=vec3(.95,1.018,1.035)*(1.-.56*radius);
 color+=(noise-.5)*(.025+strength*.052+tear*.11)+sin(FRAGCOORD.y*3.14)*.008;
 COLOR=vec4(color,1.);
}
