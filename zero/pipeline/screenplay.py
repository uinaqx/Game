"""Compile the original script, edit points, effects and player objectives.

Times use seconds. Dialogue has an authored reading window even with no
speech recordings installed. Hand inserts and physical cues use a fixed shot
clock. UIDs stay stable across subtitle edits and optional future recordings.
"""
import json
from pathlib import Path
from collections import Counter
ROOT=Path(__file__).resolve().parents[1]
GAME=ROOT/'game'
CAST={'he':'周恪','she':'许棠','lin':'严峥','du':'孟川','gate':'门禁','armor':'重甲卫兵','shao':'邵宁'}
# The same ID table drives in-game radio and the shooting script. An edit to
# a subtitle never changes the shot ID used by save files or the flashback.
LINES=json.loads((GAME/'story/lines18.json').read_text(encoding='utf-8'))
LINES.update(json.loads((GAME/'story/coast_lines.json').read_text(encoding='utf-8')))
ROLES={value:key for key,value in CAST.items()}
CUTS=[]
def add(kind,key,**kw):
    cue=dict(kind=kind,id=key,chapter=chapter,**kw)
    CUTS.append(cue)
    return cue
def cue(uid,at=-1,channel=''):
    value=LINES[uid]
    hold=uid=='silence'
    spoken='' if hold else value['text'].replace('S+', '艾斯加')
    row=dict(uid=uid,role=ROLES[value['who']],who=value['who'],text=value['text'],
             seconds=1.8 if hold else value['seconds'],read=value['note'],at=at,
             spoken=spoken,channel=channel)
    if hold:row['hold']=True
    assert len(row['text'])<=8.5*row['seconds'],uid
    return row
def shot(group,key,*script,span=0,music='',fx=None,banner='',close='',channel='',wash='',tail=.38,lead=.20,tag=''):
    for data in script:
        if not data['channel']:data['channel']=channel
    add('shot',key,group=group,lines=script,span=span,music=music,fx=fx or [],banner=banner,close=close,wash=wash,tail=tail,lead=lead,tag=tag)
def detail(key,seconds,fx=None,music='',close='',**kw):
    shot('inserts',key,span=seconds,fx=fx,music=music,close=close,**kw)
def blackout(key,span,fx=None):
    add('black',key,span=span,fx=fx or [])
def op(n,place,task,hint,air='',end=False):
    add('fight','f%02d'%n,index=n,place=place,task=task,hint=hint,air=LINES[air]["text"] if air else "",air_id=air,exit=end)
def sortie(n,place,task,hint):
    add('operation','f%02d'%n,index=n,place=place,task=task,hint=hint,air='',tag='双人协作',exit=False)
def job(game,place,title,goal,controls,choice=''):
    add('job',game,place=place,title=title,goal=goal,controls=controls,choice=choice)
def ferry_lift(name,count,tail,tag):
    script=[cue(f'{name}_{i+1:02d}') for i in range(count)]
    length=1.25+sum(row['seconds'] for row in script)+.263*(count-1)+tail
    sounds=[[.04,'brake',.35,.72],[.60,'knuckle',.98],[.94,'knuckle',.88,1.08]]
    if name=='lift_up':sounds.append([5.9,'gear',.43])
    sounds+=[[round(length-1.40,3),'knuckle',.9,.92],[round(length-1.06,3),'knuckle',.84,1.03],[round(length-.44,3),'brake',.31,.86]]
    shot('relay',name,*script,lead=1.25,tail=tail,tag=tag,fx=sounds,
         music='cage' if name=='lift_down' else 'wake_water',close='fade')
chapter=0
shot('initial','failure',
    cue('failure0', channel='radio'),
    cue('failure1'),
    cue('failure2', channel='radio'),
    cue('failure3'),
    music='rain',banner='港北物流场     /     02:17',fx=[[.03,'static',.38]],tag='死讯')
op(0,'港北检查站','闯过检查站，从枪架取枪','按住 Shift 跑。等对方出手，按 V 格挡弹反。','air0')
shot('initial','holdfire',span=3.0,music='rain',fx=[[.17,'static',.69],[1.47,'gear',.52],[2.05,'rifle',.94],[2.18,'chips',.82]],tag='偏开的枪口')
shot('echo','corner_a',span=2.6,music='rain',fx=[[.28,'wet',.67],[.66,'wet_b',.72],[1.31,'wet',.63],[1.72,'wet_b',.5]],tag='七号通风管')
op(1,'七号转运仓','穿过七号仓，追上撤退的警卫','按空格闪避，往前闪就是滑铲。躲到货箱后面再换弹。','air1')
shot('home','fidget',cue('fidget0'),
    cue('fidget1'),music='memory',banner='前一天傍晚     /     家里',fx=[[.33,'cloth',.5]],wash='warm',tag='习惯')
detail('habit',3.10,[[.48,'lighter',.92],[.97,'shut',.67],[1.83,'lighter',.88],[2.46,'shut',.74]],'memory')
shot('home','dinner',
    cue('dinner0'),
    cue('dinner1'),
    cue('dinner2'),
    cue('dinner3'),
    cue('dinner4'),
    cue('dinner5'),music='memory',tag='私下的名字')
shot('home','farewell',
    cue('farewell0'),
    cue('farewell1'),
    cue('farewell2'),
    music='memory',close='fade')
add('inspection','inspection',index=13,title='灯下穿行',place='海关查验场',
    task='左边关灯，右边断通讯。选一处解锁北门。',hint='光扫过来就躲到货箱后面。扔颗弹壳，把挡路的守卫引走。',tag='潜行')
sortie(14,'货运机场','跟邵宁去找接许棠的车','从除冰道穿过机坪，找牵引车里的行车记录仪。')
sortie(20,'引航楼','和邵宁从楼顶掩护七号车去桥头','开镜后指一名哨兵给邵宁，他就位后你打另一名。响警报也能继续。')
ferry_lift('lift_down',5,2.,'隔壁那面墙')
sortie(15,'潮汐大桥','从事故车之间打通一条救援通道','救援绞盘挡了路。去黄车旁边，和邵宁一起松开它。')
sortie(16,'旧城早市','到药房问清许棠跟谁走了','先接通药房里的电话，再掀开鱼市的卷帘门。')
op(2,'干船坞','穿过船坞，赶到高架泵站','警卫冲过来，迎面给他一下重击。','air2')
op(3,'高架泵站','跟上孟川，从检修楼梯上天台','看见红光就往旁边闪。等他冲过头，再回身反击。','chief-seen')
add('passage','service_stair',place='北楼天台',title='检修楼梯')
job('roofs','港北物流场','天台竞速','孟川上了天台。沿屋顶追上去，从消防梯追到车辆段。','按住 Shift 冲刺，按空格起跳。跳出去以后还能转向。')
sortie(17,'北楼车辆段','赶在列车驶离前找到孟川','邵宁在车下帮你放气，先把两节车厢分开。')
op(4,'北楼连廊','穿过连廊，追到值勤室','近处用霰弹打碎盾牌，也可以绕到侧面。','air4')
add('choice','watch',prompt='这台录音机还开着。',
    options=[['保留一份现场录音','拷一份，回头再听。'],['忽略','继续追孟川。']])
op(5,'值勤室','拦住孟川','第一下先挡。看见红光，往侧面闪，别跟他硬碰。','air5')
shot('chief','pin',span=2.80,fx=[[.26,'fall',.89],[1.07,'gear',.76],[1.78,'breath',.6]],music='rain',tag='最后的阻拦')
shot('chief','cut',span=1.50,fx=[[.17,'cloth',.64],[.95,'knife_out',.82]],music='rain')
detail('slash',1.6,[[.32,'cut',.72],[.63,'hurt',.38]],'rain')
shot('chief','jam',
     cue('jam0'),
     lead=.46,tail=.01,fx=[[.05,'static',.68],[.18,'snap',.79],[.25,'short',.37]],tag='断掉的半句话')
shot('chief','strike',span=.52,fx=[[.11,'light',.88],[.34,'cut',.92]],close='snap')
blackout('return',1.56,[[.30,'inject',.3]])
chapter=1
shot('wake','awake',span=3.15,fx=[[.52,'gasp',1.0],[1.18,'cloth',.47]],music='fan',wash='white',banner='移动指挥舱',tag='第一次醒来')
shot('wake','helmet',span=3.65,music='fan',
    fx=[[.16,'latch',.77],[1.44,'place',.83],[1.90,'clap',.86],[2.47,'clap',.76,.95],[3.04,'clap',.82,1.03]])
shot('wake','congratulate',
    cue('congratulate0'),
    cue('congratulate1'),
    cue('congratulate2'),
    music='fan',tag='战神计划',banner='战神计划     /     极端压力测试     S+')
shot('wake','subject',
    cue('subject0'),
    cue('subject1'),
    cue('subject2'),music='fan')
shot('wake','explain',
    cue('explain0'),
    cue('silence'),
    cue('explain1'),
    cue('explain2'),
    cue('explain3'),
    cue('explain4'),
    banner='战术潜能     /     400%',music='fan',tag='四倍')
shot('wake','doubt',
    cue('doubt0'),
    cue('doubt1'),
    cue('doubt2'),music='fan')
shot('wake','interfere',
    cue('interfere0'),
    cue('interfere1'),
    cue('interfere2'),music='fan',tag='预设台词')
shot('wake','relief',
    cue('relief0'),
    cue('relief1'),
    cue('relief2'),music='fan',tail=1.)
shot('wake','orders',
    cue('orders0'),
    cue('orders1'),
    cue('orders2'),
    cue('orders3'),music='fan',tag='实战任务')
# Protect the initial 3.1 s of synchronized gear animation. Then both
# characters continue in the same cabin. This does not insert a new save ID.
shot('wake','kit',cue('A023'),cue('A024'),cue('A025'),
    lead=3.1,tail=.76,tag='白袖标',fx=[[.25,'cloth',.8],[1.13,'latch',.8],[2.4,'slide',.87]],close='fade',music='fan')
add('passage','infirmary',place='基地港口',title='医务室')
chapter=2
job('skiff','外港航道','快艇突入','把船开过狭水道。进港后换到枪位，掩护快艇冲进暗渠。','按住方向转舵，松手回正。船接管方向后，按住开火，遇到装甲换火箭弹。')
op(6,'潮闸码头','穿过码头，找到检修通道','能绕就绕。这里一交火，后面几道岗也会收到警报。','air6')
shot('shard','splinter',span=1.90,fx=[[.13,'rifle',.76],[.33,'chips',.83],[1.22,'reload',.54]],music='rain',tag='手套')
detail('reload',3.50,[[.28,'latch',.9],[1.1,'breath',.49]],'hollow')
shot('shard','grip',
    cue('grip0'),
    cue('grip1', channel='radio'),
    cue('grip2'),
    music='hollow',tag='第一处破绽 · 左手')
shot('shard','calm',
    cue('calm0', channel='radio'),
    cue('calm1'),
    cue('calm2', channel='radio'),music='hollow',fx=[[.01,'radio',.47]])
shot('echo','corner_b',span=2.6,music='hollow',fx=[[.28,'wet',.55],[.66,'wet_b',.67],[1.31,'wet',.57],[1.72,'wet_b',.50]],tag='第二处破绽 · 七号仓')
shot('echo','kneel',
    cue('kneel0'),
    cue('kneel1'),music='hollow')
shot('echo','plan',
    cue('plan0', channel='radio'),
    cue('plan1', channel='radio'),music='hollow')
op(7,'七号转运廊','穿过转运廊，启动检修吊台','贴住货箱，沿箱边挪到墙角再探头。别让枪口碰着墙。')
job('gondola','地下泵房','检修吊台','开吊台穿过泵房，躲开火箭弹，在对岸降下吊台。','用 W、S 前后移动。到对岸后轻点微调，让白线进黄线，再按空格下降。')
op(8,'装卸井大厅','穿过大厅，接入气密门锁','两边的枪打得到中桥。前面有掩体，先看上面的连廊。')
job('bells','气密门','四键回音锁','气密门卡住了。记下备用线路亮灯的顺序。','看灯或听声音，照着按一遍。没听清可以重放。')
op(9,'下层泵站','到泵站尽头，给门锁通电','有人从正面把你压在掩体后，留意两侧。另一名守卫会绕过来。')
job('mirrors','内圈门廊','光路门锁','把两束光分别引到对应的接收器上。','点镜片或按对应数字转动它。先看光线在哪儿拐错了弯。')
sortie(18,'海堤温室','把困在温室里的伤员送出去','关掉喷淋，找到接应疏散车的电源。')
sortie(21,'岬湾公路','把两辆救护车送进渡场','盯住右侧高架，用指令呼叫火力。左侧绞盘和桥板要两人一起操作。')
job('overwatch','港区疏散线','空中掩护','接通侦察机，辨认七号车，掩护两辆救护车穿过港区。','移动准星，切到光学，放大观察车顶。确认车号后再开火。')
sortie(22,'白塔渡场','把伤员送上船，守到渡轮离岸','拦下两辆炮车，掩护船员解缆。尽量用建筑和烟幕挡住炮手的视线。')
ferry_lift('lift_up',6,2.6,'他看见了什么')
sortie(19,'海岬雷达站','让通往内环的升降机重新运转','先切断主天线，再一起接通升降机。')
op(10,'内环走廊','拿到重甲卫兵的通讯器','先对付拿火箭筒的。等他倒下，去看他身上的通讯器。','air10')
shot('heavy','down',span=2.40,fx=[[.05,'fall',.79],[.82,'static',.46],[1.56,'snap',1.],[1.61,'short',.55]],music='hollow',tag='第三处破绽 · 外号')
shot('heavy','wire',cue('wire_armor', at=0.05, channel='mask'),cue('wire0', channel='leak', at=2.45),
    span=5.76,fx=[[.02,'static',.53],[1.37,'static',.28],[5.54,'static',.5]],music='hollow',tag='周半拍')
shot('heavy','call',
    cue('call0'),
    cue('call1', channel='radio'),
    cue('call2'),
    cue('call3', channel='radio'),music='hollow')
op(11,'密室前厅','穿过前厅，靠近防爆门','离开掩体前，先看清上层连廊的枪位。','air11',True)
chapter=3
shot('vault','approach',span=2.70,fx=[[.55,'gear',.7],[1.84,'scan',.68]],music='fan',banner='地下四层     /     密室 03',tag='第四处破绽 · 门禁')
shot('vault','iris',cue('iris0', at=0.44),
    span=4.65,fx=[[.12,'tone',.54]],music='fan',tag='欢迎回家')
shot('vault','open',cue('door_answer',at=.54),span=3.6,fx=[[.18,'latch',.8],[.57,'door',.95],[3.29,'endstop',.85]],music='fan')
shot('vault','threat',span=3.30,fx=[[1.17,'step',.94],[2.27,'cloth',.59],[2.94,'alarm',.9]],music='fan')
shot('vault','trigger',span=2.20,fx=[[0.,'red',.94],[.2,'finalshot',1.],[1.24,'fall',.9],[1.63,'emp',.91]],wash='pulse',tag='零点二秒')
shot('vault','clear',span=2.85,fx=[[.05,'burn',.49],[1.54,'glass',.23]],tag='失去供电')
detail('lighter',4.60,[[.24,'ring1',.88],[.62,'ring2',.74],[.98,'ring3',.6],[1.24,'lighter',.92],[1.53,'wick',.21]],tag='掉在地上的东西')
shot('vault','recognise',cue('recognise0', at=1.26),span=4.00,tag='许棠')
shot('vault','reach',span=3.40,fx=[[.69,'drop',.95],[1.44,'fall',.50],[2.1,'cloth',.58]],music='loss')
shot('vault','hold',
    cue('hold0', at=0.22),span=4.,music='loss')
shot('vault','proof',
    cue('proof0'),
    cue('proof1', channel='archive'),
    cue('proof2', channel='archive'),
    fx=[[.12,'tick',.35]],music='loss',tag='门内的录音',banner='避难实验室     /     门禁录音     03:58')
shot('vault','truth',
    cue('truth0'),
    cue('truth1'),
    music='loss',tag='本地缓存',fx=[[4.24,'scan',.53]])
add('logs','cache',title='颈后芯片  /  本地缓存')
shot('vault','grief',cue('grief0', at=0.42),span=6.75,fx=[[.03,'cloth',.35]],music='loss',tag='慢半拍')
detail('take',1.85,[[.43,'cloth',.57],[.81,'ring3',.34],[1.24,'pocket',.71]],'loss')
shot('vault','needle',span=2.,fx=[[.70,'inject',.99],[1.39,'breath',.35]],close='snap')
blackout('again',1.92)
chapter=4
shot('repeat','awake2',span=3.15,fx=[[.52,'gasp',1.0],[1.18,'cloth',.47]],music='fan',wash='white',tag='第二次醒来')
shot('repeat','water',
    cue('water0', at=0.59),
    span=5.10,fx=[[.16,'latch',.77],[1.44,'place',.83],[2.14,'pat',.7],[3.20,'water',.67]],music='fan')
shot('repeat','report',
    cue('report0'),
    cue('report1'),
    cue('report2'),
    cue('report3'),
    cue('report4'),
    cue('report5'),
    cue('report6'),
    music='fan',tail=.44,tag='第二阶段')
shot('repeat','breathe',span=4.)
shot('repeat','cover',span=2.7)
detail('scar',2.30)
detail('pocket',4.05,[[2.44,'lighter',.35]],tag='衣袋')
shot('repeat','reply',cue('reply0', at=2.2),span=5.9,close='snap',tag='下一次')
blackout('black',2.06)
add('end','credits')

# Sort in archive order at runtime. Each record can be read again
# without changing the ending, the route, or the suspension of player control.
FILES=[]
def record(key,stamp,source,title,excerpt,*voices):
    for j,take in enumerate(voices):
        assert take['uid']=='rec_'+key+str(j)
        take['channel']='archive'
    FILES.append(dict(id=key,stamp=stamp,source=source,title=title,excerpt=excerpt,lines=voices))
record('leave','前一天  21:43','军方内线','研究员许棠带走了什么？',
       '许棠拿到了试验名单，上头那些兵，一个都没签过同意书。昨晚是我亲手把她送到药房楼上、签完转移单，回程路上落了网。后来是老孟另开车把她接进了这里。',
       cue('rec_leave0'),
       cue('rec_leave1'))
record('filter','02:11','指挥官严峥的命令','许棠的死讯是严峥编的',
       '那通电话从头到尾都是严峥设的局。港北那一仗是真的——他们给我扣了神经滤镜。我一路杀穿的“敌军”全是许棠的护卫，耳机里刺耳的电流，全是他们在冲我喊话。',
       cue('rec_filter0'),
       cue('rec_filter1'))
record('captain','02:29','护卫队频道','孟川认出了老搭档',
       '老孟从头到尾都在护着许棠。他拼死摁开腰上的干扰器，才撕开一道口子让我听见那半句真话——划开我左手，是怕我醒了再被骗，硬给我留了道擦不掉的记号。',
       cue('rec_captain0'),
       cue('rec_captain1'))
record('chair','02:31','指挥舱里的通话','周恪是怎么回到椅子上的？',
       '严峥远程打了镇静剂，把我抬回那把椅子。他舍不得洗脑，怕毁了我十年练出来的枪法，干脆编了场压力测试——连老孟咽气前那半句话，都被他顺手圆成了考题。',
       cue('rec_chair0'),
       cue('rec_chair1'))
record('return','03:56','门开以前的最后一通电话','他们为什么给我听那一声？',
       '七号车那回，我有一秒钟换个镜头，看清了车顶的床单。这回，我连她的脸都没看见。目镜把白大褂换成了黑甲。靶场里练过几千遍的那声提示一响，我的手就动了。',
       cue('rec_return0'),
       cue('rec_return1'),
       cue('rec_return2'),
       cue('rec_return3'))
record('lock','03:57','严峥给行动队的命令','为什么非得让周恪去？',
       '他们不敢强拆，怕自毁锁把名单传出去。外锁认我的虹膜，内锁只有许棠肯替我打开。头一回他说她死了，我就杀光了护着她的人；这一回他说她压根没存在过，我就亲手扣了扳机。',
       cue('rec_lock0'),
       cue('rec_lock1'),
       cue('rec_lock2'))
record('raw','02:18','北楼的现场录音','杂音里有人喊他的名字',
       '那是以前出任务时，我跟老孟之间保命的暗号。他一眼认出是我，才敢把枪放下。',
       cue('rec_raw0'))
# No exposition cards after the final question. Menu-only material is opt-in.
CHAPTERS=[['港北','北楼值勤室'],['指挥舱','压力测试'],['水路','地下堡垒'],['密室','十吨门'],['指挥舱','下一次']]
RECORDS=[
    ['01','失约','她朝我伸手，说牵住了就不许松。我答应去接她的。家里厨房那盏灯，还等着我回去换。','home','farewell'],
    ['02','举枪','隔着不到几步远，他端枪的手稳得很。可看清我脸的那一瞬间，枪口反倒自己抬高了。','initial','holdfire'],
    ['03','刀口','左手，虎口往下一寸。北楼那人死死抓着我的手腕，短刀就是顺着这儿划过去的。','inserts','reload'],
    ['04','黄漆','七号仓换了冷库白灯，风管上蹭掉的那块黄漆却分毫不差。连刮痕也能照图纸画出来？','echo','corner_b'],
    ['05','外号','我从没跟外人提过“周半拍”。只有她这么叫我——就因为头一回约会，我愣着没敢牵她。','heavy','wire'],
    ['06','它认得我','我手刚摸到爆破包，十吨门自己亮了灯。它扫过我的眼睛，对我说：欢迎回家。','vault','iris'],
    ['07','衣袋里的东西','左掌那道口子又扯着疼了一下。我把右手悄悄伸进衣袋，隔着手套，拇指顶住了那道磨出斜痕的棱角。','inserts','pocket']
]
def full():
    return dict(cuts=CUTS,records=FILES,chapters=CHAPTERS,clues=RECORDS)
def takes():
    return [t for cut in CUTS+FILES for t in cut.get('lines',[]) if not t.get('hold')]
def compile_story():
    assert len({item['id'] for item in CUTS})==len(CUTS)
    assert [q['index'] for q in CUTS if q['kind']=='fight']==list(range(12))
    assert [q['index'] for q in CUTS if q['kind']=='operation']==[14,20,15,16,17,18,21,22,19]
    assert Counter(t['id'] for t in CUTS if t['kind']=='job')==Counter(['roofs','skiff','gondola','bells','mirrors','overwatch'])
    assert len({t['uid'] for t in takes()})==len(takes())
    assert takes()[next(i for i,t in enumerate(takes()) if t['uid']=='reply0')]['text']=='明白了，长官。下一个目标是谁？'
    p=GAME/'story/route.json'
    p.write_text(json.dumps(full(),ensure_ascii=False,indent=1)+'\n',encoding='utf8')
    print(Counter(x['kind'] for x in CUTS),len(CUTS),'beats')
    print(len(takes()),'takes',sum(len(t['text']) for t in takes()),'characters')
    for role in CAST:
        ll=[t for t in takes() if t['role']==role]
        print(role,len(ll),round(sum(t['seconds']+.88 for t in ll),2))
if __name__=='__main__':compile_story()
