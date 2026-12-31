shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;

uniform highp vec4 joints[81];
uniform float detail = 1.;
uniform vec3 cloth_dye=vec3(1.);
uniform float trigger = 0.;
uniform bool omit_right_hand = false;
uniform float flash = 0.;
uniform float stain = 0.;
uniform float cutline = 2.;
uniform float reveal_from = -2.;
varying vec3 rest;

vec3 apply_rows(vec4 a, vec4 b, vec4 c, vec4 p) {
    return vec3(dot(a,p),dot(b,p),dot(c,p));
}

void vertex() {
    int i = int(UV.x + .01) * 3;
    int j = int(UV.y) * 3;
    float w = fract(UV.y);
    vec4 a = joints[i];
    vec4 b = joints[i+1];
    vec4 c = joints[i+2];
    if (w > .000004) {
        a = mix(a, joints[j], w);
        b = mix(b, joints[j+1], w);
        c = mix(c, joints[j+2], w);
    }
    rest = VERTEX;
    VERTEX = apply_rows(a,b,c,vec4(rest,1.));
    vec3 n = apply_rows(a,b,c,vec4(NORMAL,0.));
    if (detail > .5 && w > .001 && w < .999) {
        // Re-inflate a bent sleeve or trouser along its local radius. The
        // common joint itself stays put, even with a rotated parent pelvis.
        bool elbow = i==9 || i==27;
        bool knee = i==45 || i==54;
        bool shoulder = elbow && j==3;
        bool sleeve = elbow && j==i+3;
        bool wrist = (i==15 || i==33) && j==i-3;
        if (shoulder || sleeve || (knee && j==i+3) || wrist) {
            vec3 pivot = elbow ? vec3(i==9 ? -.208 : .208, .157, 0.)
                               : vec3(i==45 ? -.092 : .092, -.448, 0.);
            if (shoulder) pivot.y=.465;
            if (wrist) pivot=vec3(i==15 ? -.208 : .208,-.107,0.);
            vec3 d = rest-pivot;
            vec3 r = apply_rows(a,b,c,vec4(d,0.));
            float scale = length(joints[0].xyz);
            float restore = min(shoulder ? 2.23 : 1.84,scale*length(d)/max(.001,length(r)))-1.;
            VERTEX += r*(restore*(shoulder ? .26 : .74));
        }
    }
    // Open the web between index and middle finger around the trigger bow.
    // The bottom three fingers fan down the grip. The wrist stays anchored.
    if (trigger > .001 && i>=33 && i<=42) {
        float grasp = smoothstep(.35,.96,trigger);
        vec3 down = vec3(joints[33].z,joints[34].z,joints[35].z);
        float fan = mix(.009,.036,smoothstep(-.04,-.01,rest.z));
        if (j==36 || i==36) fan=.039;
        VERTEX += down*(fan*grasp*smoothstep(.114,.197,-rest.y));
    }
    // Slip the right index around the guard while keeping the first knuckle
    // attached to the same wrist and MCP joints.
    if (trigger > .001 && fract(UV.x) > .2) {
        float t = clamp((-.19-rest.y)/.083,0.,1.);
        float bend = smoothstep(.27,.84,t);
        vec2 xy = mix(vec2(.208-.011*t,-.19-.08*t),
                      vec2(.194-.062*(t-.53),-.234+.018*(t-.53)),bend);
        vec2 side = normalize(mix(vec2(.992,-.13),vec2(-.28,-.96),bend));
        vec3 finger = vec3(xy+side*(rest.x-.208), rest.z+.013+.014*smoothstep(0.,.74,t));
        vec3 knuckle = vec3(side*NORMAL.x+vec2(-side.y,side.x)*NORMAL.y,NORMAL.z);
        float grasp = smoothstep(.35,.96,trigger);
        VERTEX = mix(VERTEX, apply_rows(joints[33],joints[34],joints[35],vec4(finger,1.)),grasp);
        n = mix(n, apply_rows(joints[33],joints[34],joints[35],vec4(knuckle,0.)),grasp);
    }
    NORMAL = n * inversesqrt(max(dot(n,n),.00001));
    // During the lighter insert a dedicated articulated hand takes over.
    // All palm and finger islands are separate from the cuff.
    if (omit_right_hand && i>=33 && i<=42) VERTEX=vec3(0.);
    // Vest, trousers, carrier and sleeves share one dye. Keep the sewn
    // piping, lenses, skin and weapon-joint finishes true to the palette.
    int weave=int(COLOR.a*16.+.5);
    if(i<69 && (weave==0 || weave==9 || weave==10 || weave==13)) COLOR.rgb*=cloth_dye;
    if (!OUTPUT_IS_SRGB) COLOR.rgb = pow(COLOR.rgb,vec3(2.2));
}

// Rest-space fibres stay sewn to the same triangles throughout the motion.
float seed(vec3 p) {
    p = fract(p*vec3(.1031,.1030,.0973));
    p += dot(p,p.yxz+33.33);
    return fract((p.x+p.y)*p.z);
}

void fragment() {
    if (rest.y > cutline || rest.y < reveal_from) discard;
    vec3 s = COLOR.rgb;
    int type = int(COLOR.a * 16. + .5);
    vec3 n = normalize(NORMAL);
    float grazing = 1.-clamp(dot(n,VIEW),0.,1.);
    float rim = grazing*grazing*grazing;
    float pixel = max(length(dFdx(rest)),length(dFdy(rest)));
    vec2 uv = rest.xy+rest.z*vec2(.691,.334);
    float coarse = 1.-smoothstep(.0012,.0045,pixel);
    float fine = 1.-smoothstep(.00031,.0015,pixel);
    float fine_grain = 0.;
    if (detail>1.5 && pixel<.0045) {
        fine_grain = (seed(floor(rest*413.))-.5)*coarse;
    }
    ALBEDO = s*.88;
    EMISSION = s*.115 + rim*vec3(.032,.045,.056);
    METALLIC = 0.;
    ROUGHNESS = .68;
    SPECULAR = .25;
    if (type==0 || type==6 || type==8 || type==9 || type==10 || type>=14) {
        float texture_gain = .0;
        if (detail>.5 && pixel<.0045) {
            if (type==8 || type==14) {
                // Broken ribs and two alternating stitches in a wool garment.
                float rib = uv.x*(type==14 ? 207. : 132.);
                float course = uv.y*268.+.45*abs(fract(rib)-.5);
                texture_gain = cos(rib*6.2832)*.043*coarse+cos(course*6.2832)*.039*fine;
            } else if (type==6) {
                float yarn = cos((uv.y+.27*uv.x)*1950.);
                texture_gain = .051*yarn*fine;
            } else {
                // Diagonal twill or a subtle nylon check. Filter the two
                // scales separately before their projected period vanishes.
                vec2 yarn = fract(uv*108.);
                vec2 ridge = smoothstep(vec2(.424),vec2(.50),abs(yarn-.5));
                float twill = cos((uv.x+uv.y*.68)*2050.);
                texture_gain = (type==0 ? .055 : .023)*(max(ridge.x,ridge.y)-.14)*coarse;
                texture_gain += .042*twill*fine;
            }
        }
        ALBEDO *= 1.+texture_gain+.061*fine_grain;
        ROUGHNESS = type==15 ? .49 : type==8 ? .89 : .793;
        SPECULAR = type==15 ? .38 : .222;
        if(type==10){
            // Canvas magazine pouch, matte pack, woven straps. Bind space
            // keeps the surface changes registered as the chest turns.
            float flap=step(rest.z,-.178);
            float carrier=step(.147,rest.z);
            ROUGHNESS=.793-.173*flap+.072*carrier;
            SPECULAR=.241+.148*flap-.082*carrier;
            if(detail>2.5 && coarse>.0){
                ROUGHNESS+=fine_grain*.115;
                ALBEDO*=1.+.081*coarse*(seed(floor(rest*vec3(97.,135.,104.)))-.5);
            }
        }
        EMISSION += rim*s*(type==8 ? .37 : .215);
    } else if (type==1 || type==11 || type==13 || type==12) {
        // Neoprene, worn hide, moulded ceramic and the bead-blasted gun finish.
        if (type==12) {
            float blast = detail>1.5 && fine>.0 ? (seed(floor(rest*1130.))-.5)*fine : .0;
            float brush = detail>1.5 ? seed(floor(rest*vec3(492.,563.,42.)))-.5 : .0;
            ALBEDO *= 1.+blast*.044+brush*.055*fine;
            METALLIC = .34;
            ROUGHNESS = .47+blast*.072;
            SPECULAR = .42;
        } else {
            ALBEDO *= 1.+fine_grain*.066;
            ROUGHNESS = (type==11 ? .55 : type==13 ? .496 : .643)+.09*fine_grain;
            SPECULAR = type==1 ? .26 : .33;
            if(type==1 && rest.y<-.116 && rest.y>-.291){
                ROUGHNESS=.536+fine_grain*.08;
                SPECULAR=.348;
            }
        }
    } else if (type==2 || type==5) {
        METALLIC = type==5 ? .56 : .49;
        ROUGHNESS = (type==5 ? .317 : .38)+fine_grain*.079;
        SPECULAR = .56;
        EMISSION += rim*vec3(.062,.067,.073)+s*.063;
    } else if (type==3) {
        ROUGHNESS = .702;
        SPECULAR = .216;
        EMISSION += vec3(.064,.044,.041)*s+rim*s*vec3(.11,.059,.038);
        if (rest.y>.48) {
            float t=smoothstep(.555,.625,rest.y);
            float throat=1.-smoothstep(-.043,.012,rest.z);
            float tendons=abs(abs(rest.x)-.025-(rest.y-.56)*.252);
            float strip=1.-smoothstep(.0,.012,tendons);
            ALBEDO*=1.-t*.10+throat*.059*strip;
            EMISSION+=s*vec3(.029,.018,.013)*(1.-t);
        } else if (rest.y<-.103 && detail>.5 && coarse>.0) {
            // Warm finger pads, cool wrist shadows and two fine dorsal lines
            // running from the wrist towards the index and ring knuckles.
            float h=-rest.y;
            float across=abs(rest.x)-.208;
            float top=smoothstep(-.007,.013,across);
            float palm=smoothstep(.126,.159,h)*(1.-smoothstep(.189,.205,h));
            float sinew=abs(abs(rest.z+sin(h*51.)*.0021)-.014-(h-.169)*.12);
            float thread=(1.-smoothstep(.0002,.0031,sinew))*palm*top;
            float knuckles=(1.-smoothstep(.0,.005,abs(h-.195)))+
                         (1.-smoothstep(.0,.0032,abs(h-.232)));
            float cushion=smoothstep(.23,.277,h)*(1.-.77*top);
            ALBEDO+=coarse*(thread*vec3(-.028,-.011,.003)+vec3(.026,-.012,-.012)*(knuckles+cushion));
            ALBEDO*=1.+.037*fine_grain;
        }
    } else if (type==4) {
        ROUGHNESS = .19;
        SPECULAR = .61;
        EMISSION += s*.39;
    } else if (type==7) {
        EMISSION += s*.37;
    }
    // The wet mark follows the actual cloth triangles through all poses.
    if (stain > .0 && rest.z < -.04 && rest.y > .22) {
        vec2 q = (rest.xy-vec2(.084,.37))*vec2(16.,13.);
        float radius = length(q)+.079*sin(17.*q.x+4.*q.y)
                     +.083*sin(19.*q.y)+.085*cos(7.*q.y+4.*q.x);
        float ink = stain * (1.-smoothstep(.32,.97,radius));
        ALBEDO = mix(ALBEDO,min(ALBEDO,vec3(.355,.082,.067)),ink);
        ROUGHNESS = mix(ROUGHNESS,.44,ink);
        EMISSION *= 1.-.8*ink;
    }
    ALBEDO = mix(ALBEDO, vec3(1.,.94,.86), flash*.64);
    EMISSION += vec3(.72,.52,.38) * flash;
}
