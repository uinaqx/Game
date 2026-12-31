## Built-in voice bank with an optional, read-only desktop dub. Read only the filenames and line identities
## published in the script. No extraction or loading executable resources
## from outside the game. Archive metadata is never used as a path on disk.
extends RefCounted

const SHEET:="res://sound/voice_pack.json"
const PACKAGE:="零点二秒1.9.1_百炼配音.zip"
const DIRS:=["01_import","02_event","03_walk","游戏用"]
const AUDIO:=["wav","ogg","mp3"]
const MAX_FILE:=4194304
const MAX_DIRECTORY:=4194304
const MAX_ENTRIES:=4096
const CACHE_LIMIT:=6
const BANK_LIMIT:=8
const CLIP_LIMIT:=16.
var _catalog:Dictionary={}
var _index:Dictionary={}
# Insertion order is the eviction order. A null slot owns one outstanding
# threaded request. A request and a ready clip cost exactly one slot each.
var _bank:Dictionary={}
var _names:Dictionary={}
var _sources:Dictionary={}
var _cache:Dictionary={}
var _failed:Dictionary={}
var _jobs:Dictionary={}
var _remaining:=0

# Accept the game's own index before merge_into() adds personal recordings.
# Never form a res:// filename from a caller-supplied key on a cache miss.
func bind_index(takes:Dictionary)->void:
	_clear_bank()
	if _catalog.is_empty():
		_catalog=JSON.parse_string(FileAccess.get_file_as_string(SHEET))
	for id in takes:
		if not id is String or not id.replace("-","_").is_valid_identifier():continue
		var row=takes[id]
		if row is Array and row.size()==4 and row[3] is Array and not row[3].is_empty():
			_index[id]=row

func is_builtin(uid:String)->bool:
	return _index.has(uid)

static func _path(uid:String)->String:
	return "res://voice/v"+uid+".ogg"

# Collect each request exactly once, including on exit. Only an immediately
# needed cue (or shutdown) ever waits for an unfinished threaded request.
func _collect(uid:String,wait:bool)->AudioStream:
	if _bank[uid]!=null:return _bank[uid]
	var path:=_path(uid)
	if not wait and ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:return null
	var audio:=ResourceLoader.load_threaded_get(path) as AudioStreamOggVorbis
	if audio:_bank[uid]=audio
	else:_bank.erase(uid)
	return audio

func _clear_bank()->void:
	for id:String in _bank.keys():_collect(id,true)
	_bank.clear()
	_index.clear()

func _room_for_cue()->bool:
	if _bank.size()<BANK_LIMIT:return true
	for uid:String in _bank.keys():
		if _collect(uid,false) or not _bank.has(uid):
			_bank.erase(uid)
			return true
	return false

func _warm_builtin(uid:String)->void:
	if OS.has_feature("web") or _bank.has(uid):return
	var path:=_path(uid)
	if not ResourceLoader.exists(path) or not _room_for_cue():return
	if ResourceLoader.load_threaded_request(path,"AudioStreamOggVorbis")==OK:
		_bank[uid]=null

func _builtin_stream(uid:String)->AudioStream:
	var audio:AudioStream
	if _bank.has(uid):
		audio=_collect(uid,true)
		_bank.erase(uid)
	else:
		var path:=_path(uid)
		if not ResourceLoader.exists(path):return null
		audio=ResourceLoader.load(path,"AudioStreamOggVorbis") as AudioStreamOggVorbis
	if audio and not OS.has_feature("web"):
		if _room_for_cue():_bank[uid]=audio
		if _catalog.has(uid):prefetch(_catalog[uid][4])
	return audio

# Optional new lines can be delivered after the executable is built.
# Read only the exact WAV/OGG file for an unfilled script entry. No ZIP
# sweep or scanning unrelated folders on the normal installation path.
func supplement(takes:Dictionary,roots:Array)->void:
	if OS.has_feature("web"):return
	var pending:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://story/comic_lines.json"))
	pending.bridge_warning=preload("res://story/script18.gd").read("bridge_warning")
	for base:String in roots:
		var parent:=DirAccess.open(base)
		if not parent or parent.is_link("voice_patch"):continue
		var path:=base.path_join("voice_patch")
		if not DirAccess.dir_exists_absolute(path):continue
		var root:=DirAccess.open(path)
		if not root:continue
		for id:String in pending:
			if takes.has(id) or _sources.has(id) or not id.is_valid_identifier():continue
			var row:Dictionary=pending[id]
			for ext:String in ["ogg","wav"]:
				var name:="v"+id+"."+ext
				if not root.file_exists(name) or root.is_link(name):continue
				var full:=path.path_join(name)
				var size:=FileAccess.get_size(full)
				if size<17 or size>MAX_FILE:continue
				var source:={"path":full,"ext":ext,"size":size}
				var clip:=_decode(source)
				if not clip or clip.get_length()>row.seconds+.001:continue
				_sources[id]=source
				_catalog[id]=[row.who,row.text,roundi(clip.get_length()*1000.),name,""]
				takes[id]=[row.who,row.text,clip.get_length(),[]]
				break

func setup()->void:
	if OS.has_feature("web"):return
	# An explicit personal pack wins over the copy next to the executable.
	scan(["user://",OS.get_executable_path().get_base_dir()])

func scan(roots:Array)->void:
	# Changing optional search roots cannot invalidate the installed bank.
	_clear_external()
	_catalog=JSON.parse_string(FileAccess.get_file_as_string(SHEET))
	for id:String in _catalog:
		var output:String=_catalog[id][3]
		_names[output.get_file().get_basename().to_lower()]=id
		_names[id.to_lower()]=id
	for base:String in roots:
		var root:=DirAccess.open(base)
		if not root:continue
		_remaining=MAX_ENTRIES
		# Check only named voice packages and delivery directories. No
		# recursive search through arbitrary user or installation folders.
		var files:=root.get_files()
		var dirs:=root.get_directories()
		for folder in dirs:
			var name:=folder.to_lower()
			if name in DIRS or _package_name(name):
				if not root.is_link(folder):_loose(base.path_join(folder),0)
		var packs:Array[String]=[]
		for file in files:
			var name:=file.to_lower()
			if not name.ends_with(".zip") or root.is_link(file):continue
			if name==PACKAGE:packs.push_front(file)
			elif _package_name(name.get_basename()):packs.append(file)
		for file in packs.slice(0,6):
			_zip(base.path_join(file))
		if _sources.size()==_catalog.size():break

static func _package_name(name:String)->bool:
	return name in ["voice_pack","voice","百炼配音","配音"] or ("配音" in name and ("零点二秒" in name or "百炼" in name))

func _uid(name:String)->String:
	var path:=name.replace("\\","/").to_lower()
	if path.length()>1024 or path.begins_with("/") or ":" in path:return ""
	if path.get_extension() not in AUDIO:return ""
	for component in path.split("/"):
		if component==".." or component=="__macosx" or component.begins_with("._"):return ""
	return _names.get(path.get_file().get_basename(),"")

func _loose(base:String,depth:int)->void:
	if depth>8 or _remaining<=0:return
	var folder:=DirAccess.open(base)
	if not folder:return
	for name in folder.get_files():
		_remaining-=1
		if _remaining<0:return
		var id:=_uid(name)
		if id.is_empty() or _sources.has(id) or folder.is_link(name):continue
		var path:=base.path_join(name)
		var size:=FileAccess.get_size(path)
		if size>16 and size<=MAX_FILE:_sources[id]={"path":path,"ext":name.get_extension().to_lower(),"size":size}
	for dir in folder.get_directories():
		_remaining-=1
		if _remaining<0:return
		if dir.begins_with(".") or dir.to_lower() in ["__macosx","干声"] or folder.is_link(dir):continue
		_loose(base.path_join(dir),depth+1)

# ZIPReader.read_file has no upper bound on allocation. Walk the standard
# ZIP directory instead and inflate a single bounded entry on demand. Ignore
# split, encrypted, ZIP64, self-extracting and otherwise unsupported archives.
func _zip(path:String)->void:
	var f:=FileAccess.open(path,FileAccess.READ)
	if not f:return
	var length:=f.get_length()
	if length<22 or length>2147483647:return
	var start:=maxi(0,length-65557)
	f.seek(start)
	var tail:=f.get_buffer(length-start)
	var p:=tail.size()-22
	while p>=0:
		if tail[p]==0x50 and tail.decode_u32(p)==0x06054b50 and p+22+tail.decode_u16(p+20)==tail.size():break
		p-=1
	if p<0 or tail.decode_u32(p+4)!=0:return
	var count:=tail.decode_u16(p+10)
	var size:=tail.decode_u32(p+12)
	var offset:=tail.decode_u32(p+16)
	if count==0 or count!=tail.decode_u16(p+8) or count>MAX_ENTRIES or size>MAX_DIRECTORY or size<count*46 or offset+size!=start+p:return
	f.seek(offset)
	var entries:=f.get_buffer(size)
	if entries.size()!=size:return
	var found:={}
	p=0
	for i in count:
		if p+46>size or entries.decode_u32(p)!=0x02014b50:return
		var head:=p
		var n:=entries.decode_u16(head+28)
		p+=46+n+entries.decode_u16(head+30)+entries.decode_u16(head+32)
		if p>size:return
		if n<5 or n>1024 or entries.decode_u16(head+34)!=0:continue
		var method:=entries.decode_u16(head+10)
		var packed:=entries.decode_u32(head+20)
		var plain:=entries.decode_u32(head+24)
		var local:=entries.decode_u32(head+42)
		if method not in [0,8] or entries.decode_u16(head+8)&1:continue
		if packed<1 or plain<=16 or plain>MAX_FILE or packed>MAX_FILE or local+30+n+packed>offset:continue
		if method==0 and packed!=plain:continue
		var name:=entries.slice(head+46,head+46+n)
		if name.has(0):continue
		# UID basenames are ASCII even in ZIPs made with legacy Chinese
		# encodings. Treat the parent bytes as opaque, never as UTF-8.
		# Skip the dry stems in a full Bailian handoff. Avoid converting
		# legacy-encoded ZIP filenames to UTF-8 to look at the parent.
		var leaf:=name.get_string_from_ascii()
		if ("/"+leaf.replace("\\","/")).contains("/"+"干声".to_utf8_buffer().get_string_from_ascii()+"/"):continue
		var id:=_uid(leaf)
		if id.is_empty() or _sources.has(id) or found.has(id):continue
		found[id]={"path":path,"name":name,"ext":leaf.get_extension().to_lower(),
			"size":plain,"packed":packed,"at":local,"end":offset,
			"crc":entries.slice(head+16,head+20),"method":method}
	if p==size:_sources.merge(found)

static func _bytes(source:Dictionary)->PackedByteArray:
	var empty:=PackedByteArray()
	var f:=FileAccess.open(source.path,FileAccess.READ)
	if not f:return empty
	if not source.has("at"):
		if f.get_length()!=source.size:return empty
		return f.get_buffer(source.size)
	f.seek(source.at)
	var header:=f.get_buffer(30)
	if header.size()!=30 or header.decode_u32(0)!=0x04034b50 or header.decode_u16(6)&1:return empty
	var n:=header.decode_u16(26)
	if n!=source.name.size() or header.decode_u16(8)!=source.method or f.get_buffer(n)!=source.name:return empty
	var at:=f.get_position()+header.decode_u16(28)
	if at+source.packed>source.end or at+source.packed>f.get_length():return empty
	f.seek(at)
	var data:=f.get_buffer(source.packed)
	if data.size()!=source.packed or source.method==0:return data
	# The ZIP and gzip formats share a raw DEFLATE stream and CRC32.
	# Feed Godot's bounded gzip decoder a synthetic header and the directory
	# trailer, so neither forged sizes nor invalid compressed data expand
	# without a limit.
	var stream_bytes:=PackedByteArray([31,139,8,0,0,0,0,0,0,255])
	stream_bytes.append_array(data)
	stream_bytes.append_array(source.crc)
	var end:=stream_bytes.size()
	stream_bytes.resize(end+4)
	stream_bytes.encode_u32(end,source.size)
	return stream_bytes.decompress_dynamic(source.size,FileAccess.COMPRESSION_GZIP)

# The submitted WAV format is little-endian PCM16. Parse the RIFF chunks
# (including padded metadata) before allocating. This common path copies
# the PCM bytes once instead of decoding every sample to float and back.
static func _wave(data:PackedByteArray)->AudioStreamWAV:
	if data.size()<44 or data.decode_u32(0)!=0x46464952 or data.decode_u32(8)!=0x45564157:return null
	var limit:=data.decode_u32(4)+8
	if limit>data.size():return null
	var channels:=0
	var sample_rate:=0
	var bits:=0
	var encoding:=0
	var p:=12
	for block in 128:
		if p+8>limit:break
		var kind:=data.decode_u32(p)
		var size:=data.decode_u32(p+4)
		p+=8
		if p+size>limit:return null
		if kind==0x20746d66: # fmt
			if size<16:return null
			encoding=data.decode_u16(p)
			channels=data.decode_u16(p+2)
			sample_rate=data.decode_u32(p+4)
			bits=data.decode_u16(p+14)
			if channels not in [1,2] or sample_rate<8000 or sample_rate>96000:return null
		elif kind==0x61746164: # data
			if channels==0 or size==0 or bits not in [8,16,24,32]:return null
			if size>sample_rate*channels*(bits>>3)*CLIP_LIMIT:return null
			if encoding==1 and bits==16:
				if size%(channels*2)!=0:return null
				var clip:=AudioStreamWAV.new()
				clip.format=AudioStreamWAV.FORMAT_16_BITS
				clip.mix_rate=sample_rate
				clip.stereo=channels==2
				clip.data=data.slice(p,p+size)
				return clip
			if encoding in [1,3,65534]:return AudioStreamWAV.load_from_buffer(data)
			return null
		p+=size+(size&1)
	return null

static func _decode(source:Dictionary)->AudioStream:
	var data:=_bytes(source)
	if data.size()!=source.size:return null
	var clip:AudioStream
	match source.ext:
		"wav":
			var wav:=_wave(data)
			if not wav:return null
			wav.loop_mode=AudioStreamWAV.LOOP_DISABLED
			clip=wav
		"ogg":
			if data.size()<48 or data.decode_u32(0)!=0x5367674f:return null
			var ogg:=AudioStreamOggVorbis.load_from_buffer(data)
			if not ogg:return null
			ogg.loop=false
			clip=ogg
		"mp3":
			# Toy's stripped Web engine lacks the MP3 class.
			if not ClassDB.class_exists("AudioStreamMP3"):return null
			if data.slice(0,3)!=PackedByteArray([73,68,51]) and (data[0]!=255 or (data[1]&224)!=224):return null
			clip=ClassDB.instantiate("AudioStreamMP3")
			clip.set("data",data)
			clip.set("loop",false)
	if not clip:return null
	var secs:=clip.get_length()
	return clip if is_finite(secs) and secs>=.055 and secs<=CLIP_LIMIT else null

func count()->int:return _sources.size()-_failed.size()

func find_take(uid:String)->Array:
	if is_builtin(uid):return _index[uid].slice(0,3)
	if not _sources.has(uid) or _failed.has(uid):return []
	var row:Array=_catalog[uid]
	return [row[0],row[1],float(row[2])*.001]

func merge_into(takes:Dictionary)->void:
	# A supplied ZIP can add missing lines in a partial build. Never let
	# an old full-dub ZIP override an edited line or its lip animation.
	for uid:String in _sources.keys():
		if takes.has(uid):
			_sources.erase(uid)
			continue
		var row:=find_take(uid)
		if not row.is_empty():takes[uid]=row+[[]]

func _remember(uid:String,clip:AudioStream)->void:
	if not clip:
		_failed[uid]=true
		return
	_cache.erase(uid)
	while _cache.size()>=CACHE_LIMIT:_cache.erase(_cache.keys()[0])
	_cache[uid]=clip

# Use the existing worker pool rather than paying for a new OS thread at
# each line. The caller only reads a slot after its worker has completed.
static func _prepare(source:Dictionary,slot:Array)->void:
	slot[0]=_decode(source)

func _publish(required:String="",finish:=false)->void:
	for uid:String in _jobs.keys():
		var job:Dictionary=_jobs[uid]
		if not finish and uid!=required and not WorkerThreadPool.is_task_completed(job.id):continue
		WorkerThreadPool.wait_for_task_completion(job.id)
		_remember(uid,job.slot[0])
		_jobs.erase(uid)

func prefetch(uid:String)->void:
	if is_builtin(uid):
		_warm_builtin(uid)
		return
	if not _sources.has(uid) or _failed.has(uid):return
	_publish()
	if _cache.has(uid) or _jobs.has(uid) or _jobs.size()>=2:return
	var slot:=[null]
	var id:=WorkerThreadPool.add_task(_prepare.bind(_sources[uid],slot),false,"Voice cue")
	if id>=0:_jobs[uid]={"id":id,"slot":slot}

func stream(uid:String)->AudioStream:
	if is_builtin(uid):return _builtin_stream(uid)
	if not _sources.has(uid) or _failed.has(uid):return null
	_publish(uid)
	if not _cache.has(uid) and not _failed.has(uid):_remember(uid,_decode(_sources[uid]))
	var clip:AudioStream=_cache.get(uid)
	prefetch(_catalog[uid][4])
	return clip

func close()->void:
	_clear_bank()
	_clear_external()

func _clear_external()->void:
	_publish("",true)
	_cache.clear()
	_sources.clear()
	_catalog.clear()
	_names.clear()
	_failed.clear()
