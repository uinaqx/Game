// The same two characters and red moon recur, but each camera is framed separately.
// s is the supersample ratio. Avoid scaling a single landscape frame into a portrait.
module.exports=[
 {kind:'small',file:'store/capsule-small.png',w:462,h:174,s:3,shot:{x:.756,y:.462,v:1.008,turnTo:2.457,roll:-.049,pitch:.222,fov:.265,time:3.164,yaw:.221}},
 {kind:'header',file:'store/capsule-header.png',w:920,h:430,s:2,shot:{x:.751,y:.427,v:1.168,turnTo:2.4,roll:-.058,pitch:.221,fov:.304,time:6.07,yaw:.212}},
 {kind:'main',file:'store/capsule-main.png',w:1232,h:706,s:2,shot:{time:2.171,turnTo:2.366,pitch:.227,x:.768,y:.433,fov:.286,v:1.245,roll:-.073,yaw:.196,motion:'roam'}},
 {kind:'vertical',file:'store/capsule-vertical.png',w:748,h:896,s:2,shot:{x:.573,y:.356,v:1.953,turnTo:2.435,roll:-.065,pitch:.146,fov:.422,time:6.143,yaw:.051}},
 {kind:'library',file:'library/library-capsule.png',w:600,h:900,s:2,shot:{x:.54,y:.372,v:2.052,turnTo:2.385,roll:-.039,pitch:.154,fov:.39,time:4.95,yaw:.075,motion:'roam'}},
 {kind:'hero',file:'library/library-hero.png',w:3840,h:1240,s:1,shot:{x:.616,y:.469,v:1.34,turnTo:2.23,roll:-.051,pitch:.224,fov:.284,time:2.244,yaw:.019,motion:'roam'}},
 {kind:'logo',file:'library/library-logo.png',w:1280,h:720,s:2}
];
