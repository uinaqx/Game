## Validate the shipping bank through the Godot loader, after resource import.
## godot --headless --path game -s ../tests/voice_assets20.gd
extends SceneTree
const ScriptLines=preload("res://story/script18.gd")
var checks:=0
var failures:=0

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		if failures<15:printerr("FAIL ",label)

func _initialize()->void:
	var sheet:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://sound/voice_pack.json"))
	var takes:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voice/index.json"))
	var curves:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voice/articulation.json"))
	var route:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://story/route.json"))
	var film:={}
	var actors:={}
	for page:Dictionary in route.cuts+route.records:
		for row:Dictionary in page.get("lines",[]):
			if row.get("hold",false):continue
			film[row.uid]=true
			if page.get("kind","")=="shot" and row.channel=="" and row.role!="gate":actors[row.uid]=true
	check(film.size()==103 and actors.size()==73,"film and archive count")
	check(sheet.size()==414 and takes.size()>=sheet.size(),"all supplied recordings")
	check(curves.size()==actors.size(),"on-screen dialogue tracks")
	for key in ["A019","silence","tape0"]:
		check(not takes.has(key),"not an independent take "+key)
	var seconds:=0.
	var people:={}
	var paths:={}
	for key:String in sheet:check(takes.has(key),"supplied "+key)
	for key:String in takes:
		var source:Dictionary=ScriptLines.read(key)
		var row:Array=takes.get(key,[])
		check(row.size()==4,"metadata "+key)
		if row.size()!=4:continue
		check(row[0]==source.who and row[1]==source.text,"script identity "+key)
		check(row[2]<=source.seconds+.001 and (not sheet.has(key) or row[2]<=sheet[key][2]*.001+.001),"window "+key)
		check(row[3].size()==ceili(row[2]*25.-.0002),"envelope "+key)
		people[row[0]]=true
		var path:="res://voice/v"+key+".ogg"
		check(ResourceLoader.exists(path),"asset "+key)
		if not ResourceLoader.exists(path):continue
		var audio:=load(path) as AudioStreamOggVorbis
		check(audio!=null and not audio.loop,"play once "+key)
		if not audio:continue
		var length:=audio.get_length()
		check(absf(length-row[2])<.002,"real duration "+key+" "+str(length))
		seconds+=length
		paths[path]=true
		if key=="A001":
			check(row[1]=="先别急着看靶。" and absf(length-1.265)<.002 and source.seconds>=1.8,"slower trainer and reading time")
		elif key=="rec_raw0":
			var echo:=ScriptLines.read("tape0")
			check(echo.who==row[0] and echo.text==row[1] and length<echo.seconds,"shorter repeated playback")
		check(curves.has(key)==actors.has(key),"no radio mouth "+key)
		if not actors.has(key) or not curves.has(key):continue
		var curve:Array=curves[key]
		check(curve.size()==4*(2*row[3].size()+1),"50 Hz shape "+key)
		check(curve[0]==0 and curve[-4]==0,"mouth closes "+key)
		var amplitude:=[0.,0.,0.,0.]
		for j in curve.size():
			check(curve[j]>=0 and curve[j]<=99,"shape bounds "+key)
			amplitude[j%4]=maxf(amplitude[j%4],absf(curve[j]-(49.5 if j%4==1 else 0.)))
		check(amplitude[0]>4 and amplitude[1]>1 and amplitude[2]+amplitude[3]>1,"articulated "+key)
	check(paths.size()==takes.size() and people.size()==18,"every named role")
	print("Bailian ",paths.size()," recordings, ",people.size()," roles, ",curves.size()," lip tracks, ",snappedf(seconds,.001)," s, ",checks," checks, ",failures," failures")
	quit(int(failures>0))
