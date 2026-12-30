shader_type canvas_item;
render_mode unshaded;
uniform sampler2D photo:hint_screen_texture,filter_linear,repeat_disable;
void fragment(){
    vec2 uv=SCREEN_UV;
    vec2 px=SCREEN_PIXEL_SIZE*max(1.,1./(SCREEN_PIXEL_SIZE.y*860.));
    vec3 rgb=texture(photo,uv).rgb;
    vec3 r=texture(photo,uv+vec2(px.x,0.)).rgb-texture(photo,uv-vec2(px.x,0.)).rgb;
    vec3 t=texture(photo,uv+vec2(0.,px.y)).rgb-texture(photo,uv-vec2(0.,px.y)).rgb;
    float edge=smoothstep(.23,.72,length(r)+length(t));
    float l=dot(rgb,vec3(.25,.65,.1));
    vec3 paper=vec3(.986,.924,.79);
    vec3 ink=vec3(.032,.073,.144);
    float warm=smoothstep(.0,.14,rgb.r-rgb.b);
    vec3 mid=mix(vec3(.18,.44,.553),vec3(.971,.38,.152),warm);
    vec2 q=FRAGCOORD.xy*min(1.,900.*SCREEN_PIXEL_SIZE.y);
    float dots=sin(q.x*1.21+q.y*.68)*sin(q.y*1.25-q.x*.7);
    vec3 tint=mix(ink,mid,smoothstep(.093,.42,l+dots*.09));
    tint=mix(tint,paper,smoothstep(.454,.711,l+dots*.087));
    float alert=smoothstep(.27,.57,rgb.r-rgb.b)*smoothstep(.52,.85,rgb.r);
    float teal=smoothstep(.25,.48,rgb.g-rgb.r);
    vec3 dye=mix(tint,ink,edge*.91);
    COLOR=vec4(mix(dye,rgb,clamp(.105+max(alert,teal)*.895,.0,1.)),1.);
}
