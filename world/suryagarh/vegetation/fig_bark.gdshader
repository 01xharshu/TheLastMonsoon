shader_type spatial;
uniform sampler2D bark_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform vec4 bark_tint : source_color = vec4(.54,.56,.51,1.);
varying vec3 world_point;
varying vec3 world_normal;
float hash3(vec3 p){return fract(sin(dot(p,vec3(127.1,311.7,74.7)))*43758.5453);}
float noise3(vec3 p){vec3 a=floor(p);vec3 f=fract(p);f=f*f*(3.-2.*f);return mix(mix(mix(hash3(a),hash3(a+vec3(1,0,0)),f.x),mix(hash3(a+vec3(0,1,0)),hash3(a+vec3(1,1,0)),f.x),f.y),mix(mix(hash3(a+vec3(0,0,1)),hash3(a+vec3(1,0,1)),f.x),mix(hash3(a+vec3(0,1,1)),hash3(a+vec3(1,1,1)),f.x),f.y),f.z);}
void vertex(){world_point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;world_normal=normalize(mat3(MODEL_MATRIX)*NORMAL);}
void fragment(){
 vec3 p=world_point*vec3(.8,.45,.8);
 vec3 weights=pow(abs(world_normal),vec3(4.));weights/=max(dot(weights,vec3(1.)),.001);
 vec3 tex=texture(bark_texture,p.yz).rgb*weights.x+texture(bark_texture,p.xz).rgb*weights.y+texture(bark_texture,p.xy).rgb*weights.z;
 float grey=dot(tex,vec3(.2126,.7152,.0722));
 float fissure=noise3(world_point*vec3(25.,3.,25.));
 float broad=noise3(world_point*vec3(4.,1.,4.));
 ALBEDO=bark_tint.rgb*(.60+.30*broad+.20*grey)*(.84+.24*fissure);
 ROUGHNESS=.94;
 NORMAL=normalize(NORMAL-vec3(dFdx(fissure),dFdy(fissure),0.)*.3);
}
