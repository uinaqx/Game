## godot --headless --path game --script ../tests/voice_pack20.gd
## Isolated packs with a silent WAV and existing non-speech Foley. No user
## directory, save data, real recordings or shipping voice index are changed.
extends SceneTree

const Loader=preload("res://sound/voice_pack.gd")
var checks:=0
var failures:=0
var _files:Array[String]=[]
var _dirs:Array[String]=[]

func check(ok:bool,label:String)->void:
	checks+=1
	if not ok:
		failures+=1
		printerr("FAIL ",label)

func _initialize()->void:
	run.call_deferred()

func _directory(path:String)->String:
	check(DirAccess.make_dir_recursive_absolute(path)==OK,"create "+path)
	_dirs.push_front(path)
	return path

func _write(path:String,data:PackedByteArray)->void:
	var f:=FileAccess.open(path,FileAccess.WRITE)
	f.store_buffer(data)
	f.close()
	if path not in _files:_files.append(path)

func _silent(ms:int)->PackedByteArray:
	var rate:=24000
	var size:=rate*2*ms/1000
	var b:=PackedByteArray()
	b.resize(44+size)
	b.encode_u32(0,0x46464952)
	b.encode_u32(4,b.size()-8)
	b.encode_u32(8,0x45564157)
	b.encode_u32(12,0x20746d66)
	b.encode_u32(16,16)
	b.encode_u16(20,1)
	b.encode_u16(22,1)
	b.encode_u32(24,rate)
	b.encode_u32(28,rate*2)
	b.encode_u16(32,2)
	b.encode_u16(34,16)
	b.encode_u32(36,0x61746164)
	b.encode_u32(40,size)
	return b

func _archive(path:String,entries:Dictionary)->void:
	var z:=ZIPPacker.new()
	check(z.open(path)==OK,"open fixture")
	for name:String in entries:
		check(z.start_file(name)==OK,"start "+name)
		check(z.write_file(entries[name])==OK,"fixture "+name)
		check(z.close_file()==OK,"finish "+name)
	check(z.close()==OK,"close fixture")
	_files.append(path)

func run()->void:
	var temp:=OS.get_environment("TMPDIR")
	if temp.is_empty():temp=OS.get_temp_dir()
	var base:=_directory(temp.path_join("zpt_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()]))
	var first:=_directory(base.path_join("one"))
	var second:=_directory(base.path_join("two"))
	var pack:=Loader.new()
	pack.scan([first])
	check(pack.count()==0 and pack.find_take("A002").is_empty(),"no dubbing")
	check(pack.stream("A002")==null,"missing clip")
	var sheet:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(Loader.SHEET))
	check(sheet.size()==414,"complete external manifest")
	var contents:={}
	var wav:=_silent(304)
	for key:String in sheet:
		var row:Array=sheet[key]
		check(row[3].get_file().get_basename().ends_with(key),"filename "+key)
		check(row[4].is_empty() or sheet.has(row[4]),"continuation "+key)
		contents["测试/交付/"+row[3]]=wav
	_archive(first.path_join(Loader.PACKAGE),contents)
	pack.scan([first])
	check(pack.count()==414,"registered all")
	var table:={"failure0":["prior"]}
	pack.merge_into(table)
	check(table.size()==414 and table.failure0==["prior"] and not pack.stream("failure0"),"internal first")
	pack.scan([first])
	check(table.rec_raw0.size()==4 and table.rec_raw0[3]==[],"compatible film row")
	check(pack.find_take("A002")==["周恪","不是说今天只校瞄具吗？",2.47],"strict identity")
	for no_clip in ["silence","A019","tape0","missing","../failure0"]:
		check(pack.find_take(no_clip).is_empty() and not pack.stream(no_clip),"undeclared "+no_clip)
	for key:String in sheet:
		var clip:=pack.stream(key)
		check(clip!=null and is_equal_approx(clip.get_length(),.304),"read "+key)
		check(pack._cache.size()<=Loader.CACHE_LIMIT and pack._jobs.size()<=2,"bounds "+key)
	pack.prefetch("failure0")
	pack.close()
	check(pack.count()==0 and pack._cache.is_empty() and pack._jobs.is_empty(),"release")
	# A personal delivery can fill gaps, but never replace a newer edited
	# clip. Drive prefetch from an installed clip into the ZIP and back.
	var bank:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://voice/index.json"))
	if bank.has("A001") and bank.has("A003"):
		var both:={"A001":bank.A001,"A003":bank.A003}
		pack.bind_index(both)
		pack.scan([first])
		pack.merge_into(both)
		check(both.size()==414 and pack.count()==412,"mixed bank size")
		check(pack.is_builtin("A001") and not pack.is_builtin("A002"),"mixed origins")
		check(pack.stream("A001") is AudioStreamOggVorbis and pack.find_take("A001")[1]=="先别急着看靶。","built-in edit wins")
		check(pack._jobs.has("A002") and pack.stream("A002") is AudioStreamWAV,"prefetch external")
		check(pack._bank.has("A003") and pack.stream("A003") is AudioStreamOggVorbis,"prefetch internal")
		pack.close()
		check(pack._bank.is_empty() and pack._jobs.is_empty(),"drain both")

	# Some exporters drop the path components or the v/walk prefix.
	var loose:=_directory(second.path_join("VoIcE"))
	var chapter:=_directory(loose.path_join("第二关"))
	var ext:=_directory(chapter.path_join("03_WALK"))
	_write(ext.path_join("a002.WAV"),_silent(225))
	_write(ext.path_join("A002-alt.wav"),_silent(163))
	_write(ext.path_join("A002.wav.txt"),_silent(298))
	_write(ext.path_join("WALK_A003.wav"),_silent(456))
	_write(ext.path_join("vfailure0.wav"),_silent(613))
	_write(ext.path_join("UNKNOWN.wav"),_silent(620))
	_write(ext.path_join("a019.wav"),_silent(623))
	_write(ext.path_join("TAPE0.wav"),_silent(621))
	_write(ext.path_join("a004.wav"),PackedByteArray([33,77,88]))
	_write(second.path_join("voice.zip"),PackedByteArray([80,75,3,4]))
	# Exported packs contain imported oggvorbisstr objects. The ZIP fixture
	# needs a raw Ogg file, so the export test supplies the same source asset.
	var args:=OS.get_cmdline_user_args()
	var sample_path:="res://sound/cloth.ogg"
	if "--ogg-fixture" in args and args.find("--ogg-fixture")+1<args.size():
		sample_path=args[args.find("--ogg-fixture")+1]
	var sample:=FileAccess.get_file_as_bytes(sample_path)
	check(sample.slice(0,4).get_string_from_ascii()=="OggS","raw Ogg fixture available")
	var large:=PackedByteArray()
	large.resize(Loader.MAX_FILE+1)
	var package:=second.path_join("零点二秒_百炼配音新版.ZIP")
	_archive(package,{"old/01_IMPORT/FAILURE0.wav":_silent(531),"A005.Wav":large,
		"01_import/vfailure1.OGG":sample,"04_wrong/../failure2.wav":wav,
		"02_event/F14_OPENING_01.wav":wav,"03_walk/badA005.wav":wav,
		"__MACOSX/A006.wav":wav,"03_walk/.A005.wav":wav,
		"干声/01_import/vfailure1.ogg":_silent(179),"干声/03_walk/walk_A005.wav":wav,
		"f14_OPENING_01-copy.wav":wav,"03_walk/A020.wav":wav.slice(0,91)})
	pack.scan([second])
	check(pack.count()==6,"sparse pack")
	var tier:=pack.stream("A002")
	check(tier!=null and is_equal_approx(tier.get_length(),.225),"bare UID and loose files first")
	check(pack.stream("A002")==tier,"reuse stream")
	var story:=pack.stream("failure0")
	check(story!=null and is_equal_approx(story.get_length(),.613),"ignore duplicate")
	check(pack.stream("failure1") is AudioStreamOggVorbis,"Ogg from archive")
	check(pack.stream("f14_opening_01") is AudioStreamWAV,"event")
	check(pack.stream("A020")==null and pack.find_take("A020").is_empty(),"malformed file")
	check(pack.count()==5,"bad recording tracked")
	check(pack.stream("A005")==null and pack.stream("A006")==null,"invalid archive entries")
	check(pack.stream("failure2")==null,"no traversal")
	check(not FileAccess.file_exists(second.path_join("failure2.wav")),"no extraction")
	pack.scan([second,first])
	check(pack.count()==414 and is_equal_approx(pack.stream("A002").get_length(),.225),"multiple roots")
	pack.scan([second])
	_write(ext.path_join("a002.WAV"),_silent(256))
	check(pack.stream("A002")==null,"ignore changed size")
	pack.close()
	# A truncated directory must not expose a subset by accident.
	var payload:=FileAccess.get_file_as_bytes(package)
	_write(package,payload.slice(0,payload.size()-6))
	pack.scan([second])
	check(not pack.stream("failure1"),"truncated external ZIP")
	pack.close()
	var patches:=_directory(second.path_join("voice_patch"))
	_write(patches.path_join("vpanel_board.wav"),_silent(668))
	_write(patches.path_join("vpanel_watch.wav"),_silent(8000))
	_write(patches.path_join("vpanel_tower.wav"),_silent(600))
	_write(patches.path_join("vbridge_warning.wav"),_silent(1125))
	_write(patches.path_join("vfailure0.wav"),_silent(1000))
	var original:={"panel_tower":["kept"]}
	pack.supplement(original,[second])
	check(original.size()==3 and original.panel_tower==["kept"],"only valid, missing lines")
	check(original.has("panel_board") and original.panel_board[0]=="邵宁","comic patch")
	check(original.has("bridge_warning") and original.bridge_warning[1]=="小心，前方有敌人。","bridge patch")
	check(not original.has("panel_watch") and not original.has("failure0"),"late clip and unrelated ID ignored")
	pack.prefetch("panel_board")
	check(pack.stream("panel_board")!=null and pack.stream("bridge_warning")!=null,"patch files in voice player")
	pack.close()
	for file:String in _files:DirAccess.remove_absolute(file)
	for path:String in _dirs:DirAccess.remove_absolute(path)
	print("External pack ",checks," checks, ",failures," failures")
	quit(0 if failures==0 else 1)
