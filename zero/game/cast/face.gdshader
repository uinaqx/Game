shader_type spatial;
render_mode cull_back, diffuse_lambert_wrap, specular_schlick_ggx;

// UV.x selects one part of the joint-space face. UV.y is -1 or +1 on
// paired features. Coordinates here are local millimetres, before head pose.
uniform highp vec4 expression=vec4(0.0);
uniform highp vec4 control=vec4(0.0);
uniform highp vec3 articulation=vec3(0.);
uniform highp vec2 gaze=vec2(0.);
uniform highp vec3 person=vec3(0.);
uniform float detail=1.;
uniform vec3 cloth_dye=vec3(1.);
uniform float optic_rain=0.;
uniform float cutline=2.;
uniform float reveal_from=-2.;
uniform float flash=0.;
uniform float tears=0.;
varying highp vec3 rest;
varying highp vec3 live;

float boxfill(vec2 p,vec2 extent,float feather){
    vec2 q=abs(p)-extent;
    return 1.-smoothstep(-feather,feather,max(q.x,q.y));
}
float band(float n,float size,float aa){return 1.-smoothstep(size-aa,size+aa,abs(n));}
float random_cell(vec2 cell){return fract(52.982*fract(dot(cell,vec2(.06711,.005837))));}
float grow(){return 1.+.286*control.y+.048*expression.w-.088*max(expression.z,0.);}
void vertex(){
    vec3 p=VERTEX*1000.;
    rest=p;
    float tag=UV.x;
    float side=UV.y;
    float rel=p.x*side-68.;
    if(tag>10.5 && tag<11.5){
        float y=(p.y-105.)*grow()+gaze.y*.62;
        p.y=105.+mix(y,-6.+(p.y-105.)*.082,expression.x);
        p.y+=.95*side*control.z;
    }else if(tag>11.5 && tag<12.5){
        float x=p.x/38.;
        float talk=expression.y;
        float curve=expression.z*15.7+person.x*1.5;
        float upper=p.y-18.;
        float shape=1.-.52*x*x;
        p.y=18.+curve*(x*x-.18)+control.z*x*5.3;
        p.y+=upper*(.62-.16*person.x+talk*4.31*shape);
        p.y-=talk*7.1*shape+articulation.z*1.43;
        p.x*=1.+.18*expression.z-.338*articulation.x+.195*articulation.y-.124*control.w+.19*person.z;
        p.z-=talk*1.8+articulation.x*1.27;
    }else if(tag>12.5 && tag<13.5){
        float y=127.+2.*person.x;
        p.y+=mix((y-105.)*(grow()-1.)+gaze.y*.62,101.-y,expression.x);
        p.y+=.95*side*control.z;
    }else if(tag>13.5 && tag<14.5){
        p.y+=14.9*expression.w+control.x*(6.-rel*.436)+side*control.z*14.1;
        p.x-=side*(3.*control.w+control.x*1.4);
    }
    if(tag>9.5 && tag<10.5) COLOR.rgb*=cloth_dye;
    live=p;
    VERTEX=p*.001;
    if(!OUTPUT_IS_SRGB)COLOR.rgb=pow(COLOR.rgb,vec3(2.2));
}

vec3 eye(vec2 p,float side,float aa,inout vec3 light){
    vec2 coords=p-vec2(side*68.,105.);
    float open=1.-smoothstep(.53,.939,expression.x);
    vec2 center=coords-vec2(gaze.x*2.42-side*2.8,gaze.y*1.63+2.1);
    float edge=max(abs(coords.x)-27.,abs(coords.y)-19.);
    float under=smoothstep(0.,8.,edge)*.18+.16*smoothstep(6.,25.,coords.y);
    vec3 wet=vec3(.963,.905,.845)*(1.-under);
    float halfWidth=16.2+2.33*person.x-1.12*control.w;
    float iris=boxfill(center,vec2(halfWidth,20.6+person.x*1.8),aa);
    vec3 ink=mix(vec3(.133,.090,.105),vec3(.294,.171,.117),person.x);
    ink=mix(ink,vec3(.122,.181,.181),person.y);
    ink=mix(ink,vec3(.211,.132,.082),person.z);
    float low=boxfill(center+vec2(0.,11.),vec2(halfWidth-3.7,6.5),aa);
    ink+=low*vec3(.143,.108,.081);
    float pupil=boxfill(center-vec2(0.,3.5),vec2(halfWidth*.621,15.52),aa);
    ink=mix(ink,vec3(.052,.049,.065),pupil);
    float reflection=boxfill(center-vec2(5.6,7.8),vec2(3.74,5.02),aa);
    reflection+=.49*boxfill(center+vec2(6.7,11.2),vec2(2.37),aa);
    wet=mix(wet,ink,iris);
    wet=mix(wet,vec3(.976,.993,1.),reflection);
    light+=open*(vec3(.88,.969,1.)*reflection*.55+wet*.132);
    return mix(vec3(.182,.091,.088),wet,open);
}

void fragment(){
    if(rest.y*.001+.607>cutline || rest.y*.001+.607<reveal_from)discard;
    vec3 paint=COLOR.rgb;
    float mat=UV.x;
    float aa=clamp(max(fwidth(rest.x),fwidth(rest.y))*.59,.32,3.6);
    float facing=clamp(dot(normalize(NORMAL),VIEW),0.,1.);
    float rim=pow(1.-facing,3.);
    float rough=.75;
    float metal=0.;
    float gloss=.197;
    float bounce=.129;
    vec3 extra=vec3(0.);
    if(mat<1.5){
        rough=.712;
        bounce=.174;
        gloss=.156;
        if(mat<.5 && rest.z<-129.){
            vec2 p=rest.xy;
            float ax=abs(p.x);
            vec2 q=vec2(ax-68.,p.y-105.);
            float socket=boxfill(q-vec2(0.,5.),vec2(38.,27.+person.x*2.),aa+4.);
            float upper=smoothstep(158.,219.,p.y);
            float flush=boxfill(vec2(ax-103.,p.y-64.),vec2(33.,12.),aa+5.4);
            paint*=1.-.133*socket-.172*upper-.07*smoothstep(113.,174.,ax);
            paint=mix(paint,paint*vec3(1.026,.793,.757),flush*(.36+.56*person.x));
            paint*=1.-.086*person.z*(1.-smoothstep(-31.,32.,p.y));
            if(tears>0. && ax>37. && ax<115.){
                float path=abs(ax-84.-3.4*step(p.y,54.)-2.8*step(p.y,28.));
                float run=step(86.-tears*(p.x<0.?107.:85.),p.y)*step(p.y,87.);
                float drop=band(path,3.15,aa)*run;
                paint=mix(paint,vec3(.67,.706,.735),.43*drop);
                extra+=vec3(.55,.78,.88)*drop*(.21+.64*band(path,1.4,aa));
                rough-=.37*drop;
            }
        }
    }else if(mat<3.5 || (mat>8.5 && mat<9.5)){
        // A few broad planes break up the crop in rear views. No strands
        // or noise that could shimmer in a distant traversal camera.
        float crown=smoothstep(47.,276.,rest.y);
        float cells=random_cell(floor(vec2(rest.x+.65*rest.z,rest.y)*vec2(.043,.028)));
        paint*=.91+.125*crown+(.5-cells)*.063;
        extra+=vec3(.028,.035,.049)*rim;
        rough=.58;
        gloss=.284;
    }else if(mat<4.5 || (mat>7.5 && mat<8.5)){
        rough=.79;bounce=.1;
    }else if(mat<5.5 || (mat>9.5 && mat<10.5)){
        rough=mat<5.5?.385:.597;
        metal=mat<5.5?.42:.151;
        gloss=.357;
        if(mat>9.5){
            // Smooth the coated leading lip against the grain of the shell.
            float lip=step(134.,rest.y)*step(rest.z,-151.);
            rough=.631-.217*lip;
            gloss=.311+.091*lip;
            if(detail>2.5)rough+=.104*(random_cell(floor(rest.xy*.78))-.5)*(1.-smoothstep(.3,1.35,aa));
        }
    }else if(mat<6.5){
        // The hard rectangular visor and the patrol lenses share one coat.
        vec3 reflected=reflect(-VIEW,normalize(NORMAL));
        float x=rest.x*.0059;
        float y=(rest.y-105.)*.0128-.147*x+reflected.y*.28;
        float line=band(y-.222,.014,aa*.012);
        float shade=smoothstep(-.22,.4,y);
        float glint=band(y-.085,.061,aa*.012);
        vec3 sky=mix(vec3(.02,.067,.093),vec3(.137,.366,.463),shade);
        extra+=sky+line*vec3(.126,.27,.321)+vec3(.028,.061,.094)*glint;
        extra+=vec3(.109,.183,.183)*rim;
        paint*=.364;metal=.358;gloss=.52;rough=.223;
        if(optic_rain>.5){
            vec2 grid=rest.xy*vec2(.086,.131);
            float v=random_cell(floor(grid));
            float rad=length(fract(grid)-vec2(.34+v*.37,.5))-.045-.11*v;
            extra+=vec3(.193,.258,.315)*step(.723,v)*band(rad,.041,.078);
            float crane=band(x+.38,.015,.014)*step(-.35,y)*step(y,.181);
            crane+=band(y-.15+.14*(x+.38),.011,.02)*band(x+.42,.178,.03);
            extra-=vec3(.043,.082,.092)*crane;
            extra+=vec3(.98,.543,.2)*band(y+.216-.054*x,.027,.03)*step(.71,fract(x*7.56));
        }
    }else if(mat<7.5){
        extra+=paint*.83;
    }else if(mat>10.5 && mat<11.5){
        paint=eye(rest.xy,UV.y,aa,extra);
        rough=.48;gloss=.143;
    }else if(mat>11.5 && mat<12.5){
        float x=abs(rest.x);
        float y=rest.y-18.;
        float width=expression.y;
        float open=smoothstep(.07,.21,width);
        vec3 dark=vec3(.192,.063,.068);
        float teeth=smoothstep(.14,.409,width)*(1.-.7*articulation.x);
        teeth*=boxfill(vec2(x,y-2.86+articulation.y*.76),vec2(30.,.78+.26*articulation.z),.38);
        float tongue=boxfill(vec2(x,y+2.97),vec2(22.,1.16),.55)*smoothstep(.26,.7,width);
        dark=mix(dark,vec3(.636,.245,.227),tongue);
        dark=mix(dark,vec3(.962,.862,.738),teeth);
        paint=mix(paint,dark,open);
        extra+=paint*.092;
        gloss=.081;rough=.9;
    }else{
        gloss=.105;rough=.79;
    }
    ALBEDO=mix(paint*.892,vec3(1.,.946,.88),flash*.64);
    ROUGHNESS=rough;
    METALLIC=metal;
    SPECULAR=gloss;
    EMISSION=paint*bounce+rim*vec3(.031,.044,.055)+extra+vec3(.72,.52,.38)*flash;
}
