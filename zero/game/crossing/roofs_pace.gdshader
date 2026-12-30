shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never;
uniform highp vec4 joints[81];
uniform bool skin = false;
uniform float strength = 1.;
void vertex() {
    if (skin) {
        int a = int(UV.x+.01) * 3;
        int b = int(UV.y+.000002) * 3;
        float w = fract(UV.y);
        vec4 x = mix(joints[a], joints[b], w);
        vec4 y = mix(joints[a+1], joints[b+1], w);
        vec4 z = mix(joints[a+2], joints[b+2], w);
        vec4 v = vec4(VERTEX, 1.);
        VERTEX = vec3(dot(x,v),dot(y,v),dot(z,v));
        NORMAL = normalize(vec3(dot(x.xyz,NORMAL),dot(y.xyz,NORMAL),dot(z.xyz,NORMAL)));
    }
}
void fragment() {
    float edge = pow(1.0-abs(dot(normalize(NORMAL), VIEW)), 1.72);
    ALBEDO = mix(vec3(.044,.53,.61),vec3(.63,.99,.87),edge);
    ALPHA = (.12+.47*edge) * strength;
}
