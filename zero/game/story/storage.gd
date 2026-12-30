extends RefCounted
## Local snapshots are deliberately scoped to this title. Practice and screening
## keep the campaign slot intact. Only the user can send or replace a cloud save.
# 1.0 used numeric offsets, including card screens which no longer exist.
const LEGACY_ORDER:=["failure","f00","holdfire","holdfire","corner_a","f01","fidget","fidget","habit","dinner","farewell","f02","f03","f03","service_stair","roofs","f04","watch","f05","f05","pin","cut","slash","jam","strike","return","awake","helmet","congratulate","subject","explain","doubt","interfere","relief","orders","kit","infirmary","skiff","f06","splinter","reload","grip","calm","corner_b","corner_b","kneel","plan","f07","gondola","f08","bells","bells","f09","mirrors","mirrors","f10","down","wire","call","f11","approach","iris","open","threat","trigger","clear","lighter","recognise","reach","hold","proof","truth","cache","grief","take","needle","again","awake2","water","report","breathe","cover","scar","pocket","reply","black","credits"]
var taught:Dictionary={}
const Arsenal=preload("res://combat/arsenal.gd")
# Resolve the old offsets through stable keys, including routes where an
# older save has already crossed an entrance. A chapter can never be awarded
# just by loading a current version twice.
const INTRODUCED:=["f14","f15","f16","f17","f18","f19"]
const Race=preload("res://crossing/roofs_race.gd")
const PRIMARY="user://zero02.json"
const SAFE="user://zero02.backup"
const TEMP="user://zero02.pending"
const BASE={"sound":true,"voice":4,"music":3,"effects":4,"difficulty":1,"quality":1,"reduced":false,"captions":true,"auto":true,"vibration":true,"look":1,"fps":false,"large":false,"comic":false}
const COUNTS={"at":90,"choice":1,"seed_no":2147483000,"stage":4,"deck":26,"falls":500000,"lost":99999,"hits":500000,"perfects":500000,"kills":500000,"best":500000,"heard":127,"page":6,"clues":127,"jobs":5}
var prefs:Dictionary=BASE.duplicate()
const LINKS:={"f01":0,"inspection":1,"f03":2,"f17":3,"f05":4,"f07":6,"f09":8,"f10":9,"f11":10,"f02":11,"f06":12,"gondola":13,"f08":14}
var records:Dictionary={}
var trial:Dictionary={}
var show_pace:=true
var rooftop_plus:=0.
var range_best:=0
var testing:=false
var durable:=true
var saved_at:=-5000
var host
var slot:Dictionary={}
var cuts:Array=[]
var seen:=-1
var badges:=0
var watched:=false
var clock:=0.

static func start(seed_no:int)->Dictionary:
	return {"version":5,"patrol":{},"hot_from":-1,"link":-1,"plant":0,"covert":0,"hides":[],"reader":-1,"bypassed":0,"incidents":0,"silent":false,"weapon":"rifle","cleared":false,"armed":false,"pier":false,"aided":false,"at":0,"choice":-1,"seed_no":seed_no,"stage":0,"deck":0,"falls":0,"lost":0,"hits":0,"perfects":0,"kills":0,"best":0,"heard":0,"page":0,"clues":0,"jobs":0,"elapsed":0.,"lap":0.,"records":{}}

func _number(v)->bool:return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v))
func _record(name:String)->bool:
	return name in ["roofs","pigeon","skiff","gondola","mirrors","bells"] or name.begins_with("battle") and name.length()<=12
func _translate(index:int)->int:
	if index<0 or index>=LEGACY_ORDER.size():return -1
	for i in cuts.size():
		if cuts[i].id==LEGACY_ORDER[index]:return i
	return -1

func _legacy_index(number:int,rev:int)->int:
	if rev==2:return _translate(number)
	if rev>=5:return number
	var card:=0
	for i in cuts.size():
		var key:String=cuts[i].id
		if key in INTRODUCED or (rev==3 and key=="inspection"):continue
		if number==card:return i
		card+=1
	return -1

func _upgrade(raw):
	if not raw is Dictionary:return raw
	if raw.get("version")==3 or raw.get("version")==4:
		if not _number(raw.get("at")) or raw.at<0 or raw.at>80 or raw.at!=floor(raw.at):return {}
		var old:Dictionary=raw.duplicate(true)
		old.at=_legacy_index(int(raw.at),int(raw.version))
		if old.at<0:return {}
		if old.get("link")==3 and cuts[old.at].id=="f04":
			for i in cuts.size():
				if cuts[i].id=="f17":old.at=i
		old.version=5
		old.erase("patrol")
		return old
	if raw.get("version")!=2:return raw
	if not _number(raw.get("at")) or raw.at!=floor(raw.at) or raw.at<0 or raw.at>=LEGACY_ORDER.size():return {}
	var next:Dictionary=raw.duplicate(true)
	next.erase("perks")
	next.version=5
	next.at=_translate(int(raw.at))
	next.weapon="rifle"
	next.cleared=false
	next.armed=raw.at>1
	if LEGACY_ORDER[int(raw.at)]=="skiff":
		next.stage=clampi(int(raw.stage),0,2) if _number(raw.get("stage")) else 0
		next.lap=0.
	return next

func good(raw)->bool:
	if not (raw is Dictionary) or raw.get("version")!=5:return false
	for k in COUNTS:
		if not _number(raw.get(k)) or raw[k]!=floor(raw[k]):return false
		if raw[k]<(-1 if k=="choice" else 0) or raw[k]>COUNTS[k]:return false
	if raw.at>=cuts.size():return false
	for k in ["reader","incidents","bypassed","covert","hot_from","link","plant"]:
		if raw.has(k) and (not _number(raw[k]) or raw[k]!=floor(raw[k])):return false
	if int(raw.get("hot_from",-1)) not in [-1,6,7,8,9,10,11]:return false
	if int(raw.get("plant",0))<0 or int(raw.get("plant",0))>15:return false
	if raw.get("link",-1)<-1:return false
	if raw.get("link",-1)>=0:
		if LINKS.get(cuts[int(raw.at)].id,-1)!=int(raw.link) or raw.get("cleared",false):return false
	if int(raw.get("reader",-1)) not in [-1,0,1]:return false
	if raw.get("reader",-1)>=0 and cuts[int(raw.at)].id!="inspection":return false
	if raw.get("covert",0)<0 or raw.get("covert",0)>63:return false
	if raw.get("incidents",0)<0 or raw.get("incidents",0)>9999:return false
	if raw.get("bypassed",0)<0 or raw.get("bypassed",0)>31:return false
	for k in ["elapsed","lap"]:
		if not _number(raw.get(k)) or raw[k]<0. or raw[k]>1.e8:return false
	if not raw.get("records") is Dictionary:return false
	if raw.get("weapon") not in Arsenal.WEAPONS:return false
	var patrol=raw.get("patrol",{})
	if not patrol is Dictionary:return false
	if not patrol.is_empty():
		if cuts[int(raw.at)].kind!="operation" or raw.get("link",-1)!=-1:return false
		for key in ["task","mask","x","z","seconds"]:
			if not _number(patrol.get(key)):return false
		if (patrol.task!=1 and patrol.task!=2) or patrol.mask!=floor(patrol.mask) or patrol.mask<0 or patrol.mask>=1<<22:return false
		if absf(patrol.x)>32. or absf(patrol.z)>150. or patrol.seconds<0. or patrol.seconds>1.e8:return false
	if not raw.get("cleared") is bool or not raw.get("armed") is bool:return false
	if raw.cleared and cuts[int(raw.at)].kind!="fight":return false
	for key in raw.records:
		if not key is String or not _record(key) or not _number(raw.records[key]) or raw.records[key]<0. or raw.records[key]>1.e8:return false
	for i in int(raw.at):
		if cuts[i].kind=="choice" and raw.choice<0:return false
	if raw.stage>0 and cuts[int(raw.at)].id!="skiff":return false
	if raw.deck>0 and cuts[int(raw.at)].id!="roofs":return false
	return true

func safe_copy(raw:Dictionary)->Dictionary:
	var out:=start(1)
	for k in COUNTS:out[k]=int(raw[k])
	out.aided=raw.get("aided",false)==true
	for k in ["elapsed","lap"]:out[k]=float(raw[k])
	for k in ["weapon","cleared","armed"]:out[k]=raw[k]
	out.reader=int(raw.get("reader",-1))
	out.incidents=int(raw.get("incidents",0))
	out.bypassed=int(raw.get("bypassed",0))
	out.covert=int(raw.get("covert",0))
	out.hot_from=int(raw.get("hot_from",-1))
	out.link=int(raw.get("link",-1))
	out.plant=int(raw.get("plant",0))
	var patrol:Dictionary=raw.get("patrol",{})
	if not patrol.is_empty():
		out.patrol={"task":int(patrol.task),"mask":int(patrol.mask),"x":float(patrol.x),"z":float(patrol.z),"seconds":float(patrol.seconds)}
	var hides=raw.get("hides",[])
	if out.reader>=0 and hides is Array and hides.size()<=5:
		for rec in hides:
			if not rec is Array or rec.size()!=6:continue
			if not rec.all(func(v):return _number(v) and absf(v)<1000.):continue
			if rec[0]!=floor(rec[0]) or rec[0]<0 or rec[0]>=5 or (rec[5]!=0 and rec[5]!=1):continue
			out.hides.append([int(rec[0]),float(rec[1]),float(rec[2]),float(rec[3]),float(rec[4]),int(rec[5])])
	out.silent=raw.get("silent",false)==true
	out.pier=raw.get("pier",false)==true
	var point=raw.get("exit_at")
	if raw.cleared and point is Array and point.size()==2 and _number(point[0]) and _number(point[1]) and absf(point[0])<16. and absf(point[1])<54.:
		out.exit_at=[float(point[0]),float(point[1])]
	for k in raw.records:out.records[k]=float(raw.records[k])
	return out

func open(route:Array)->void:
	cuts=route
	# Seed the first desktop launch only. Existing quality and FPS choices win.
	if OS.has_feature("zero_desktop"):
		prefs.quality=0
		prefs.frame_limit=0
		prefs.fullscreen=true
	if testing:return
	if OS.has_feature("web"):
		host=JavaScriptBridge.get_interface("PostOffice")
	if host:
		if host.touch:prefs.quality=0
		var local=host.readLocal()
		if local is String and read(local):return
	for name in [PRIMARY,SAFE]:
		if FileAccess.file_exists(name) and read(FileAccess.get_file_as_string(name)):return

func read(raw:String)->bool:
	if raw.length()<2 or raw.length()>65000:return false
	var p:=JSON.new()
	if p.parse(raw)!=OK or not p.data is Dictionary:return false
	var obj:Dictionary=p.data
	if obj.get("story")!="0.2" or not obj.get("run") is Dictionary:return false
	if not obj.run.is_empty():
		obj.run=_upgrade(obj.run)
		if not good(obj.run):return false
		slot=safe_copy(obj.run)
	else:slot={}
	if obj.get("options") is Dictionary:
		for k in prefs:
			var x=obj.options.get(k)
			if typeof(prefs[k])==TYPE_BOOL:
				if typeof(x)==TYPE_BOOL:prefs[k]=x
			elif _number(x):prefs[k]=clampi(int(x),0,4 if k in ["music","effects","voice"] else 3 if k=="quality" else 2)
	seen=clampi(int(obj.seen),-1,cuts.size()-1) if _number(obj.get("seen")) else -1
	if seen>=0 and _number(obj.get("revision",2)) and int(obj.get("revision",2)) in [2,3,4]:
		seen=_legacy_index(int(obj.seen),int(obj.get("revision",2)))
		if not slot.is_empty():seen=maxi(seen,slot.at)
	taught.clear()
	if obj.get("taught") is Dictionary:
		for k in obj.taught:
			if k is String and k.length()<25 and obj.taught[k]==true:taught[k]=true
	badges=clampi(int(obj.badges),0,127) if _number(obj.get("badges")) else 0
	watched=obj.get("watched",false)==true
	if not watched:prefs.comic=false
	trial=Race.checked(obj.get("trial"))
	show_pace=obj.get("pace",true)!=false
	var rank=obj.get("rooftop_plus")
	rooftop_plus=float(rank) if _number(rank) and rank>0. and rank<=Race.TARGET+.00001 else .0
	var score=obj.get("range_best")
	range_best=int(score) if _number(score) and score>0. and score<=20000. and fmod(float(score),5.)==0. else 0
	records={}
	if obj.get("best") is Dictionary:
		for key in obj.best:
			if _record(key) and _number(obj.best[key]) and obj.best[key]>0. and obj.best[key]<1.e8:
				records[key]=float(obj.best[key])
	return true

func save()->bool:
	if testing:return true
	var raw:=dump()
	var web:bool=host!=null and bool(host.writeLocal(raw))
	var disk:=false
	var f:=FileAccess.open(TEMP,FileAccess.WRITE)
	if f:
		f.store_string(raw)
		f.flush()
		var ok:bool=f.get_error()==OK
		f.close()
		if ok:
			var dir=DirAccess.open("user://")
			if dir:
				if dir.file_exists(PRIMARY):dir.rename(PRIMARY,SAFE)
				disk=dir.rename(TEMP,PRIMARY)==OK
	durable=web or disk
	if durable:saved_at=Time.get_ticks_msec()
	return durable
func dump()->String:
	# The local time trial never travels through the host cloud save.
	return JSON.stringify({"story":"0.2","revision":5,"taught":taught,"options":prefs,"run":slot,"seen":seen,"badges":badges,"watched":watched,"best":records,"trial":trial,"pace":show_pace,"rooftop_plus":rooftop_plus,"range_best":range_best})

func record_trial(attempt:Dictionary,falls:int=-1)->bool:
	var verified:=Race.checked(attempt)
	if verified.is_empty():return false
	# The fastest clean two-beam run and the absolute PB need not be the same.
	var plus:bool=Race.awarded(verified.time,verified.route,falls) and (rooftop_plus<=0. or verified.time<rooftop_plus-.0001)
	if plus:rooftop_plus=verified.time
	if verified.time+.0001>=trial.get("time",INF):
		if plus:save()
		return false
	trial=verified
	records.roofs=verified.time
	save()
	return true
func campaign(s:Dictionary)->void:
	slot=s.duplicate(true)
	seen=maxi(seen,int(slot.at))
	badges|=int(slot.clues)
	if seen==cuts.size()-1:watched=true
	save()
func record(k:String,t:float,immediate:=true)->bool:
	if t<=0. or t>=records.get(k,INF):return false
	records[k]=t
	if immediate:save()
	return true
func backup(restore:bool)->void:
	if not host or not host.cloudReady or host.busy:return
	if restore:host.recover()
	elif not slot.is_empty():host.backup(JSON.stringify(slot))
func restore(raw:String)->Dictionary:
	var p:=JSON.new()
	if raw.length()>16384 or p.parse(raw)!=OK:return {}
	var data=_upgrade(p.data)
	return safe_copy(data) if good(data) else {}
