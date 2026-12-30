## A silent performance for the current subtitle. Timing is derived from the
## displayed sentence, never from an archived speaker or a previous recording.
## Clip-local coordinates make a pause, backward seek and replay identical.
extends RefCounted

const SHORT:="的了地得吧呢啊呀嘛么吗这着就可和你我"
const ROUNDED:="我活或过说不有于遇出手住去做知都咕扭哭中数入武回声护"
const OPEN:="爸妈拿他她吧家下杀话打哪把还卡啊大那假咔哒张炸开怕划伤"
const CLOSED:="把爸不别怕没脉门每吗面包马半妈慢明白碰拍们部片拼平名兵命"
const TEETH:="发反复飞放分封防犯法方夫风佛"
const HISS:="是说死时失声识谁上手去知站证装长正真找战指挥杀试谢想醒十些"
const STOP:="。？！!?；;：:"
const COMMA:="，,、"
const EDGES:=" 	\n「」『』【】“”‘’（）()《》"
var _centres:=PackedFloat32Array()
var _widths:=PackedFloat32Array()
var _vowels:=PackedVector4Array()
var _duration:=.0
var _beats:=.0

func set_text(row:Dictionary,span:float)->void:
	_centres.clear();_widths.clear();_vowels.clear()
	_duration=maxf(.1,span)
	var text:String=row.get("spoken","")
	if text.is_empty():text=row.text
	var cursor:=.29
	var pause:=.0
	var accent:=true
	for ch in text:
		if ch in EDGES:continue
		if ch in STOP:
			pause=maxf(pause,1.23)
			continue
		if ch in COMMA:
			pause=maxf(pause,.68)
			continue
		if ch in "…—":
			pause=minf(2.35,pause+.98)
			continue
		if pause>.0:
			cursor+=pause;accent=true;pause=.0
		var stress:=.173 if accent else .0
		var amount:=.82 if ch in SHORT else 1.
		var width:=amount+stress+(.105 if ch in OPEN else .0)
		var gap:float=(.37 if ch in ROUNDED else .62 if ch in OPEN else .451)+.39*stress
		var purse:=.39 if ch in ROUNDED else -.135 if ch in OPEN else .078
		var labial:=.64 if ch in TEETH else -.64 if ch in CLOSED else .0
		var hiss:=.46 if ch in HISS else .0
		_centres.append(cursor+width*.56)
		_widths.append(width)
		_vowels.append(Vector4(gap*amount,purse,labial,hiss))
		cursor+=width;accent=false
	_beats=cursor+.381+minf(pause,.643)

func sample(seconds:float)->Vector4:
	if seconds<=.0 or seconds>=_duration-.035 or _centres.is_empty():return Vector4.ZERO
	var t:=seconds/(_duration-.035)*_beats
	var j:=_centres.bsearch(t)
	var shape:=Vector4.ZERO
	for i in range(maxi(0,j-1),mini(j+1,_centres.size())):
		var point:=_vowels[i]
		var d:float=(t-_centres[i])/_widths[i]
		var vowel:=1.-smoothstep(.04,.674,absf(d))
		var approach:=1.-smoothstep(.036,.46,absf(d+.31))
		var hold:=1.-smoothstep(.07,.76,absf(d+.055))
		if point.z<0.:vowel*=1.-approach
		shape.x+=point.x*vowel
		shape.y+=point.y*hold
		shape.z=maxf(shape.z,point.z*approach)
		shape.w=maxf(shape.w,point.w*approach)
	return shape
