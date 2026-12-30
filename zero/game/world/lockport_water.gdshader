shader_type spatial;
render_mode unshaded, fog_disabled, cull_back;

// A shallow harbour under a grey sky. The quays, crane and pilot boat
// have simple analytical silhouettes. No scene copy or reflection camera.
uniform sampler2D weave : filter_linear_mipmap, repeat_enable;
uniform float tide = 0.;
uniform bool economy = false;
varying vec3 world;

void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float near_line(float distance_to_line,float radius){
	return 1.-smoothstep(radius*.26,radius,abs(distance_to_line));
}

void fragment(){
	vec2 p=world.xz;
	vec3 eye=CAMERA_POSITION_WORLD-world;
	float depth=max(.01,length(eye));
	eye/=depth;
	vec2 uv=p*vec2(.067,.22);
	vec2 flow=tide*vec2(.013,.037);
	vec3 a=texture(weave,uv+flow).rgb;
	vec2 b=a.bg;
	if(!economy){
		vec2 slant=mat2(vec2(.79,.61),vec2(-.61,.79))*p;
		b=texture(weave,slant*vec2(.046,.144)-flow+a.gb*.113).bg;
	}
	vec2 wave=(a.bg-.5)*vec2(.166,.218)+(b-.5)*vec2(.136,.121);
	vec3 n=normalize(vec3(wave.x,1.,wave.y));
	vec3 ray=reflect(-eye,n);
	float facing=clamp(1.-dot(n,eye),.0,1.);
	float fresnel=.215+.756*facing*facing*facing;
	// Reflect a broken overcast sky between the galleries. The view angle
	// controls how much green water shows below the surface.
	vec3 sea=vec3(.073,.193,.171)+vec3(.054,.067,.049)*a.r;
	sea*=.869+.27*b.y;
	vec3 sky=mix(vec3(.809,.776,.691),vec3(.384,.467,.494),smoothstep(.0,.72,ray.y));
	float occlusion=1.;
	float highlight=.0;
	float crest=.0;
	// Distance from this water pixel to the nearest *closed* edge. Both
	// side cuts must drain out to sea without a seam across their mouths.
	float coping=2.;
	float inv_y=1./max(.086,ray.y);
	vec2 chamber=abs(p-vec2(-.4,-24.3));
	if(chamber.x<4.43&&chamber.y<9.33){
		float edge=min(4.4-chamber.x,9.3-chamber.y);
		coping=edge;
		occlusion=.53+.47*smoothstep(.0,.97,edge+a.b*.172);
		crest=near_line(edge-.163-.371*a.r,.169);
		// Exit of the reflected ray through the low sea wall.
		vec2 d=(vec2(4.4,9.3)-(p+vec2(.4,24.3))*sign(ray.xz))/max(vec2(.02),abs(ray.xz));
		float wall_height=ray.y*min(d.x,d.y);
		vec2 foot=p+ray.xz*min(d.x,d.y);
		vec3 upper=mix(vec3(.292,.346,.336),sky,smoothstep(1.,4.4,wall_height));
		if(!economy){
			// The far leaf and its pale inspection ring sit behind the
			// lower sill. Clip their reflection to the open part of the lock.
			if(ray.z<-.12 && wall_height>.94){
				vec2 gate=vec2(p.x,-.93)+ray.xy*((-43.35-p.y)/ray.z);
				vec2 offset=gate-vec2(-5.98,6.61);
				float iron=(1.-smoothstep(5.93,6.67,max(abs(offset.x),abs(offset.y))));
				float rim=near_line(length(offset)-3.12,.56);
				upper=mix(upper,vec3(.392,.193,.151)+rim*.21,iron*.72);
			}
			// Two beams, trolley and splayed supports of the travelling crane.
			vec2 span=p+ray.xz*(9.214*inv_y)+vec2(.4,24.284);
			float beam=near_line(abs(span.y)-1.124,1.061);
			float block=near_line(span.x+.616,1.762)*near_line(span.y,2.33);
			float foot_z=abs(foot.y+24.284)-clamp(3.19-.242*wall_height,1.069,3.19);
			float pillar=near_line(foot_z,.72)*(1.-smoothstep(7.15,9.36,wall_height));
			upper=mix(upper,vec3(.418,.209,.145),max(max(block,beam),pillar)*.921);
			float edge_light=near_line(foot.y+24.284,1.581)*near_line(wall_height-8.375,1.171);
			highlight+=.221*edge_light;
		}
		sky=mix(vec3(.116,.163,.162),upper,smoothstep(.62,1.63,wall_height));
		float berth=abs(fract((foot.y+33.6)/2.325)-.5);
		highlight+=.245*near_line(berth,.159)*near_line(wall_height-1.119,.232);
	}else{
		// Both mouths open onto this same horizon. Apply the bank to the
		// full water strip before adding local silhouettes on either side.
		float bank=abs(p.x+ray.x*(7.7*inv_y));
		sky*=1.-.329*smoothstep(35.,48.,bank);
		if(p.x>4.5 && p.x<17. && p.y> -12.5 && p.y<2.1){
			coping=min(p.x-4.6,max(p.x-16.,7.2-abs(p.y+5.2)));
			// Rotate the same way as the cutter. Narrow towards the bow and
			// the dark boot stripe runs uninterrupted under its curved stem.
			mat2 boat=mat2(vec2(.99428,-.1068),vec2(.1068,.99428));
			vec2 local=boat*(p-vec2(8.32,-5.3));
			float w=1.477-1.065*smoothstep(1.721,4.587,local.y);
			float gap=max(abs(local.x)-w,abs(local.y)-4.437);
			occlusion=.436+.564*smoothstep(-.172,1.228,gap+.274*(a.b-.45));
			crest=near_line(gap-.147-.313*a.g,.237);
			vec2 hull=local+boat*ray.xz*(1.091*inv_y);
			float broadside=near_line(hull.x,2.485)*near_line(hull.y+.21,6.16);
			sea+=vec3(.113,.123,.104)*smoothstep(10.8,16.,p.x);
			sky=mix(sky,vec3(.178,.22,.215),broadside);
			if(!economy){
				float stripe=near_line(abs(hull.x)-w,.291);
				sky=mix(sky,vec3(.502,.196,.133),stripe*near_line(hull.y,5.1));
				vec2 marker=local+boat*ray.xz*(3.552*inv_y);
				float lens=near_line(marker.x+1.137,.48)*near_line(marker.y-.813,.57);
				sky+=vec3(.616,.046,.023)*lens;
			}
		}else{
			sea+=vec3(.113,.123,.104);
		}
		if(p.y>10. && p.y<22.4 && abs(p.x)<14.5){
			// A darker stripe below the overhanging bridge and a broken
			// image of the returning gallery. No second scene render.
			float quay=20.95+.67*smoothstep(6.34,6.95,abs(p.x));
			coping=max(quay-p.y,abs(p.x)-11.72);
			vec2 nose=abs(p-vec2(.0,19.35))-vec2(1.72,1.73);
			occlusion*=.44+.56*smoothstep(-.14,1.14,max(nose.x,nose.y));
			if(!economy && ray.z>.18){
				vec2 wall=vec2(p.x,-.93)+ray.xy*((quay-p.y)/ray.z);
				float span=1.-smoothstep(10.9,12.,abs(wall.x));
				float cap=6.32-2.22*smoothstep(6.51,7.03,abs(wall.x));
				float apron=1.-smoothstep(cap-.42,cap+.21,wall.y);
				float dark=near_line(wall.x,5.94)*near_line(wall.y-2.18,3.11);
				float opening=near_line(wall.x,2.04)*near_line(wall.y-1.63,1.874);
				float ripple=.47*(a.g+b.x-1.);
				sky=mix(sky,vec3(.343,.368,.335)-.113*dark+ripple+.184*opening,.87*span*apron);
				highlight+=.159*near_line(wall.x,2.)*near_line(wall.y-4.02,.221);
			}
		}
		if(p.x< -9.7 && p.y> -27.1 && p.y< -16.9){
			coping=min(-9.8-p.x,max(-16.-p.x,5.-abs(p.y+22.)));
			float shade=1.-smoothstep(13.2,19.8,-p.x);
			sea-=vec3(.064,.081,.062)*shade;
			vec2 foot=p+vec2(16.037,21.544);
			vec2 reflection=foot+ray.xz*(2.8*inv_y);
			sky*=1.-.633*near_line(reflection.x,1.257)*near_line(reflection.y,1.17);
			occlusion=1.-.46*near_line(foot.x,1.165)*near_line(foot.y,1.097);
		}
	}
	// Reuse the two wave fields for the broken, drifting line of scum
	// along the concrete. No coplanar decals, extra samplers or time step.
	if(coping<.94){
		occlusion*=.68+.32*smoothstep(.03,.67,coping+.23*(a.g-.5));
		if(!economy){
			float wash=near_line(coping-.16-.42*b.x,.134);
			crest=max(crest,wash*smoothstep(.37,.71,a.g));
			highlight+=.135*wash*smoothstep(.51,.74,b.y);
		}
	}
	float glint=clamp(dot(ray,vec3(.606,.622,-.496)),.0,1.);
	float sun=smoothstep(.976,.999,glint)*.474+smoothstep(.887,.994,glint)*.166;
	float scraps=crest*smoothstep(.452,.831,a.r+b.x*.266);
	vec3 result=mix(sea,sky,fresnel)*occlusion;
	result+=vec3(.996,.891,.741)*sun*occlusion;
	result+=vec3(.667,.803,.714)*(highlight+scraps*.53);
	float fog=1.-exp(-.021*max(.0,depth-3.27));
	result=mix(result,vec3(.796,.772,.714),fog);
	ALBEDO=OUTPUT_IS_SRGB?result:pow(max(vec3(.0),result),vec3(2.2));
}
