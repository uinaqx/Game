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
CAST={'he':'周恪','she':'许棠','lin':'严峥','du':'孟川','gate':'门禁','armor':'重甲卫兵'}
CUTS=[]
def add(kind,key,**kw):
    cue=dict(kind=kind,id=key,chapter=chapter,**kw)
    CUTS.append(cue)
    return cue
def line(role,text,seconds,read='',at=-1,spoken='',channel=''):
    return dict(role=role,who=CAST[role],text=text,seconds=seconds,read=read,at=at,spoken=spoken or text,channel=channel)
def shot(group,key,*script,span=0,music='',fx=None,banner='',close='',channel='',wash='',tail=.38,lead=.20,tag=''):
    # Pauses share the camera clock but never consume a recording number.
    for j,data in enumerate(t for t in script if not t.get('hold')):
        data['uid']=('wire_armor' if data['role']=='armor' else 'wire0') if key=='wire' else key+str(j)
        if not data['channel']:data['channel']=channel
    add('shot',key,group=group,lines=script,span=span,music=music,fx=fx or [],banner=banner,close=close,wash=wash,tail=tail,lead=lead,tag=tag)
def detail(key,seconds,fx=None,music='',close='',**kw):
    shot('inserts',key,span=seconds,fx=fx,music=music,close=close,**kw)
def blackout(key,span,fx=None):
    add('black',key,span=span,fx=fx or [])
def op(n,place,task,hint,air='',end=False):
    add('fight','f%02d'%n,index=n,place=place,task=task,hint=hint,air=air,exit=end)
def sortie(n,place,task,hint):
    add('operation','f%02d'%n,index=n,place=place,task=task,hint=hint,air='',tag='双人协作',exit=False)
def job(game,place,title,goal,controls,choice=''):
    add('job',game,place=place,title=title,goal=goal,controls=controls,choice=choice)
def h(text,seconds,read='',**kw):return line('he',text,seconds,read,**kw)
def m(text,seconds,read='',**kw):return line('she',text,seconds,read,**kw)
def c(text,seconds,read='',**kw):return line('lin',text,seconds,read,**kw)

chapter=0
shot('initial','failure',
    c('周恪，去接许棠的车……晚了一步。',3.7,'隔着电台放轻声音，故意把坏消息拆开说',channel='radio'),
    h('许棠呢？让她接。',2.28,'没听完就抢话，后半句急'),
    c('她死了。北楼的守备队长开的枪。',3.8,'短暂停顿，确信对方听清了才交代凶手',channel='radio'),
    h('北楼。把位置发给我。',2.45,'咽一下再开口，声音突然压得很低'),
    music='rain',banner='港北物流场     /     02:17',fx=[[.03,'static',.38]],tag='死讯')
op(0,'港北检查站','闯过检查站，从枪架取枪','按住 Shift 跑。等对方出手，按 V 格挡弹反。','他们在喊什么？')
shot('initial','holdfire',span=3.0,music='rain',fx=[[.17,'static',.69],[1.47,'gear',.52],[2.05,'rifle',.94],[2.18,'chips',.82]],tag='偏开的枪口')
shot('echo','corner_a',span=2.6,music='rain',fx=[[.28,'wet',.67],[.66,'wet_b',.72],[1.31,'wet',.63],[1.72,'wet_b',.5]],tag='七号通风管')
op(1,'七号转运仓','穿过七号仓，追上撤退的警卫','按空格闪避，往前闪就是滑铲。躲到货箱后面再换弹。','这么近，他怎么会打偏？')
shot('home','fidget',m('别动，领子又翻进去了。',2.6,'替他理领子，想找点事做'),
    h('手好凉。',1.38,'碰到她的手才说，不追问'),music='memory',banner='前一天傍晚     /     家里',fx=[[.33,'cloth',.5]],wash='warm',tag='习惯')
detail('habit',3.10,[[.48,'lighter',.92],[.97,'shut',.67],[1.83,'lighter',.88],[2.46,'shut',.74]],'memory')
shot('home','dinner',
    m('又嫌我吵了？',2.08,'低头看手里的打火机，有点心虚'),
    h('不吵。你一紧张就爱掀它的盖儿。',3.69,'对她笑，轻轻提醒'),
    m('头回约会，我攥着打火机，朝你伸了半天手。',4.45,'想起当时的窘样，故意抬手比画'),
    h('还以为你要给我点烟。我说，谢谢，不抽。',4.1,'学着当时一本正经地推辞，自己先笑了'),
    m('我想让你牵我呀，周半拍。',2.97,'埋怨里带笑，昵称放轻'),
    h('嘘。说好了，这外号就你能叫。',3.18,'半开玩笑，声音只够她听见'),music='memory',tag='私下的名字')
shot('home','farewell',
    m('那明天你来接我，我再把手伸给你呢？',5.06,'笑意变淡，认真地等他接话'),
    h('你现在伸手试试。',2.36,'逗她，已经在等她伸手'),
    m('这回牵住了，可不许松啊。',2.94,'手心相触时声音放轻，别刻意煽情'),
    music='memory',close='fade')
add('inspection','inspection',index=13,title='灯下穿行',place='海关查验场',
    task='左边关灯，右边断通讯。选一处解锁北门。',hint='光扫过来就躲到货箱后面。扔颗弹壳，把挡路的守卫引走。',tag='潜行')
sortie(14,'货运机场','跟邵宁去找接许棠的车','从除冰道穿过机坪，找牵引车里的行车记录仪。')
sortie(15,'潮汐大桥','从事故车之间打通一条救援通道','救援绞盘挡了路。去黄车旁边，和邵宁一起松开它。')
sortie(16,'旧城早市','到药房问清救护车的去向','先接通药房里的电话，再掀开鱼市的卷帘门。')
op(2,'干船坞','穿过船坞，赶到高架泵站','警卫冲过来，迎面给他一下重击。','又是那阵电流声。')
op(3,'高架泵站','跟上孟川，从检修楼梯上天台','看见红光就往旁边闪。等他冲过头，再回身反击。','栈道上那个……是孟川！')
add('passage','service_stair',place='北楼天台',title='检修楼梯')
job('roofs','港北物流场','天台竞速','孟川上了天台。沿屋顶追上去，从消防梯追到车辆段。','按住 Shift 冲刺，按空格起跳。跳出去以后还能转向。')
sortie(17,'北楼车辆段','赶在列车驶离前找到孟川','邵宁在车下帮你放气，先把两节车厢分开。')
op(4,'北楼连廊','穿过连廊，追到值勤室','用重击破盾，也可以绕到持盾警卫身后。','他进了值勤室。')
add('choice','watch',prompt='这台录音机还开着。',
    options=[['保留一份现场录音','拷一份，回头再听。'],['忽略','继续追孟川。']])
op(5,'值勤室','拦住孟川','第一下先挡。看见红光，往侧面闪，别跟他硬碰。','他把门关上了。')
shot('chief','pin',span=2.80,fx=[[.26,'fall',.89],[1.07,'gear',.76],[1.78,'breath',.6]],music='rain',tag='最后的阻拦')
shot('chief','cut',span=1.50,fx=[[.17,'cloth',.64],[.95,'knife_out',.82]],music='rain')
detail('slash',1.6,[[.32,'cut',.72],[.63,'hurt',.38]],'rain')
shot('chief','jam',
     line('du','停下！不是我杀的——她根本没死！他们给你戴的是……',5.322,'受伤后急促嘶哑，拼命叫停，最后一个字被硬生生截断'),
     lead=.46,tail=.01,fx=[[.05,'static',.68],[.18,'snap',.79],[.25,'short',.37]],tag='断掉的半句话')
shot('chief','strike',span=.52,fx=[[.11,'light',.88],[.34,'cut',.92]],close='snap')
blackout('return',1.56,[[.30,'inject',.3]])
chapter=1
shot('wake','awake',span=3.15,fx=[[.52,'gasp',1.0],[1.18,'cloth',.47]],music='fan',wash='white',banner='移动指挥舱',tag='第一次醒来')
shot('wake','helmet',span=3.65,music='fan',
    fx=[[.16,'latch',.77],[1.44,'place',.83],[1.90,'clap',.86],[2.47,'clap',.76,.95],[3.04,'clap',.82,1.03]])
shot('wake','congratulate',
    c('恭喜，【战神计划】极端压力测试结束，综合评级 S+。',5.7,'有节制的赞许，像给老下属报成绩',spoken='恭喜，战神计划极端压力测试结束。综合评级，艾斯加。'),
    h('测试？我刚才还在北楼……',3.1,'还没喘匀，眼神找不到焦点'),
    c('就当做了场梦。你一直坐在这把椅子上。',4.0,'说得笃定，手指向他坐着的椅子'),
    music='fan',tag='战神计划',banner='战神计划     /     极端压力测试     S+')
shot('wake','subject',
    h('不对。接许棠的车呢？',3.14,'突然想起电话，急着打断'),
    c('许棠？',1.59,'略停，像在辨认人名'),
    h('我女朋友啊。',1.94,'因为对方不认识她而发急'),music='fan')
shot('wake','explain',
    c('小周，没有许棠这个人。她是系统拿你的记忆拼出来的。',6.05,'轻声，把他的名字放慢，留一点消化时间'),
    dict(h('……',1.8,'没有台词。周恪低下眼睛，没接话。'),uid='silence',hold=True,spoken=''),
    c('还记得你俩吃饭的时候，厨房那盏灯没亮吗？你家那盏还没修吧？',6.4,'等他回神，像在提醒他一件家常事'),
    h('你们让我跟她过日子，再告诉我她死了？',4.03,'想起她理衣领的样子，难以置信'),
    c('嗯。我想看你能为她拼到哪一步。',3.3,'直视他，平静得理所当然'),
    c('就这么一通电话，你的战术评分就到了平时的四倍。哪种兴奋剂能做到？',7.18,'前半句看着数据说，后半句像在感叹'),
    banner='战术潜能     /     400%',music='fan',tag='四倍')
shot('wake','doubt',
    h('可孟川临死前还说，她没死。',3.39,'仍然被那双眼睛困住'),
    c('他说「他们给你戴的是……」？',2.9,'学孟川说到一半就停下'),
    h('你怎么知道？',1.55,'突然抬头'),music='fan')
shot('wake','interfere',
    c('那句话是我加的。报告里叫「认知干扰项」。',4.6,'语带笑意，像主动坦白一个小把戏'),
    c('就差最后一刀。万一你杀错人了呢？我想看看你会不会停。',5.78,'反问时放慢，给对方留出考虑的空隙'),
    c('你没停。天生就是当兵的料。',3.24,'压低语气，带一丝自豪'),music='fan',tag='预设台词')
shot('wake','relief',
    h('那我刚才……没杀人？',2.75,'难以置信，试探着求证'),
    c('一个都没。',1.38,'给他一个确定的回答'),
    h('那就好。',1.68,'长出一口气，肩膀放松'),music='fan',tail=1.)
shot('wake','orders',
    c('还能动吗？这回得来真的了。',2.92,'收住笑意，转向地图'),
    c('恐怖分子把指挥部藏在港区地下。坐快艇进暗渠，沿检修通道往里走。',7.06,'边指地图边说明路线，地名说清楚'),
    c('头目在最里面，穿黑色重甲。一看见他，立刻击毙。',4.75,'黑色重甲稍重，末句简短'),
    h('明白，长官。',1.54,'恢复军人的应答，仍有些疲惫'),music='fan',tag='实战任务')
shot('wake','kit',span=3.1,fx=[[.25,'cloth',.8],[1.13,'latch',.8],[2.4,'slide',.87]],close='fade',music='fan')
add('passage','infirmary',place='基地港口',title='医务室')
chapter=2
job('skiff','外港航道','快艇突入','把船开过狭水道。进港后换到枪位，掩护快艇冲进暗渠。','按住方向转舵，松手回正。船接管方向后，按住开火，遇到装甲换火箭弹。')
op(6,'潮闸码头','穿过码头，找到检修通道','能绕就绕。这里一交火，后面几道岗也会收到警报。','沿着码头往里走。')
shot('shard','splinter',span=1.90,fx=[[.13,'rifle',.76],[.33,'chips',.83],[1.22,'reload',.54]],music='rain',tag='手套')
detail('reload',3.50,[[.28,'latch',.9],[1.1,'breath',.49]],'hollow')
shot('shard','grip',
    h('长官，我左手在流血。',2.9,'低头，话说得比平时慢'),
    c('能握枪吗？',1.295,'很快地问，像确认一件小事',channel='radio'),
    h('能。可这道口子……是孟川拿刀划的。',4.28,'确认掌心刀口，越说越轻'),
    music='hollow',tag='伤口')
shot('shard','calm',
    c('你把椅子扶手攥裂了。医务兵从你手里挑出来两块塑料碴。',5.91,'对答毫无迟疑，像亲眼看过',channel='radio'),
    h('我怎么没印象？',1.96,'搜索记忆，疑虑加深'),
    c('你还没醒呢。别分心。前面就是七号仓。',4.1,'顺手岔开话题，回到任务',channel='radio'),music='hollow',fx=[[.01,'radio',.47]])
shot('echo','corner_b',span=2.6,music='hollow',fx=[[.28,'wet',.55],[.66,'wet_b',.67],[1.31,'wet',.57],[1.72,'wet_b',.50]],tag='还是七号')
shot('echo','kneel',
    h('右拐有个矮箱子，再往前两步……得低头。',4.24,'身体先动，嘴里下意识跟着念'),
    h('连风管上蹭掉的漆都一样。',3.19,'看清一道划痕，停顿'),music='hollow')
shot('echo','plan',
    c('测试场是照着他们的图纸搭的，连桌椅都摆在原位。',5.26,'觉得理所当然，耐心解释',channel='radio'),
    c('没白练吧？',1.49,'玩笑掩饰焦虑',channel='radio'),music='hollow')
op(7,'七号转运廊','穿过转运廊，启动检修吊台','贴住货箱，沿箱边挪到墙角再探头。别让枪口碰着墙。')
job('gondola','地下泵房','检修吊台','开吊台穿过泵房，躲开火箭弹，在对岸降下吊台。','用 W、S 前后移动。到对岸后轻点微调，让白线进黄线，再按空格下降。')
op(8,'装卸井大厅','穿过大厅，接入气密门锁','两边的枪打得到中桥。前面有掩体，先看上面的连廊。')
job('bells','气密门','四键回音锁','气密门卡住了。记下备用线路亮灯的顺序。','看灯或听声音，照着按一遍。没听清可以重放。')
op(9,'下层泵站','到泵站尽头，给门锁通电','有人从正面把你压在掩体后，留意两侧。另一名守卫会绕过来。')
job('mirrors','内圈门廊','光路门锁','把两束光分别引到对应的接收器上。','点镜片或按对应数字转动它。先看光线在哪儿拐错了弯。')
sortie(18,'海堤温室','把困在温室里的伤员送出去','关掉喷淋，找到接应疏散车的电源。')
sortie(19,'海岬雷达站','让通往内环的升降机重新运转','先切断主天线，再一起接通升降机。')
op(10,'内环走廊','拿到重甲卫兵的通讯器','先对付拿火箭筒的。等他倒下，去看他身上的通讯器。','他耳机里有动静。')
shot('heavy','down',span=2.40,fx=[[.05,'fall',.79],[.82,'static',.46],[1.56,'snap',1.],[1.61,'short',.55]],music='hollow',tag='面罩里的人声')
shot('heavy','wire',line('armor','周……半拍。你听。',2.06,'隔着面罩，吃力重复耳机里的称呼',at=.05,channel='mask'),m('周半拍？是我。你听见了吗？',3.02,'通讯破损，着急又不敢喊得太大声',channel='leak',at=2.45),
    span=5.76,fx=[[.02,'static',.53],[1.37,'static',.28],[5.54,'static',.5]],music='hollow',tag='周半拍')
shot('heavy','call',
    h('那人扯断了耳机线。我听见许棠的声音了。',4.42,'盯着断线，报事实时已经开始发抖'),
    c('把外放关了。他们接进了你的频道。',3.44,'罕见地抢了一句，随即稳住',channel='radio'),
    h('她叫我周半拍。长官，这外号就我俩知道。',4.24,'逼他解释，长官两个字咬得很重'),
    c('周恪，抬头看。你信一段录音，还是信自己的眼睛？',5.07,'回避那句质问，转而命令他相信自己的眼睛',channel='radio'),music='hollow')
op(11,'密室前厅','抵达防爆门，扫描门禁','没惊动守卫就直接去扫描。警报已经传到这里的话，得先解决守卫。','我去装炸药。',True)
chapter=3
shot('vault','approach',span=2.70,fx=[[.55,'gear',.7],[1.84,'scan',.68]],music='fan',banner='地下四层     /     密室 03',tag='最后一道门')
shot('vault','iris',line('gate','虹膜与生物特征匹配，欢迎回家。',3.7,'门禁播报，前半句平稳，欢迎语带一点家用设备的温和',at=.44),
    span=4.65,fx=[[.12,'tone',.54]],music='fan',tag='欢迎回家')
shot('vault','open',span=3.6,fx=[[.18,'latch',.8],[.57,'door',.95],[3.29,'endstop',.85]],music='fan')
shot('vault','threat',span=3.30,fx=[[1.17,'step',.94],[2.27,'cloth',.59],[2.94,'alarm',.9]],music='fan')
shot('vault','trigger',span=2.20,fx=[[0.,'red',.94],[.2,'finalshot',1.],[1.24,'fall',.9],[1.63,'emp',.91]],wash='pulse',tag='零点二秒')
shot('vault','clear',span=2.85,fx=[[.05,'burn',.49],[1.54,'glass',.23]],tag='失去供电')
detail('lighter',4.60,[[.24,'ring1',.88],[.62,'ring2',.74],[.98,'ring3',.6],[1.24,'lighter',.92],[1.53,'wick',.21]],tag='掉在地上的东西')
shot('vault','recognise',h('许棠？',1.44,'几乎没有声音，认出了她',at=1.26),span=4.00,tag='许棠')
shot('vault','reach',span=3.40,fx=[[.69,'drop',.95],[1.44,'fall',.50],[2.1,'cloth',.58]],music='loss')
shot('vault','hold',
    h('许棠，看我一眼。就一眼……',3.52,'抱紧她，第二遍近乎哀求',at=.22),span=4.,music='loss')
shot('vault','proof',
    line('gate','防卫电磁脉冲已释放。外接设备已断开。回放开门记录。',5.3,'实验室门禁的自动播报，语速不随现场变化'),
    m('别开枪！是周恪。他来接我了。',3.72,'急着叫停身边的人，认出人后松口气',channel='archive'),
    m('我来开门。他认得我这只打火机。',3.41,'说给身边的人听，相信打火机能让周恪认出自己',channel='archive'),
    fx=[[.12,'tick',.35]],music='loss',tag='门内的录音',banner='避难实验室     /     门禁录音     03:58')
shot('vault','truth',
    h('她朝我伸手……是想让我认出她。',4.03,'试着复述刚才听见的话，尾音塌下去'),
    line('gate','发现通讯记录。来源，周恪颈后的备用芯片。',4.83,'门禁自动报出接入设备'),
    music='loss',tag='本地缓存',fx=[[4.24,'scan',.53]])
add('logs','cache',title='颈后芯片  /  本地缓存')
shot('vault','grief',h('我怎么偏偏这回……没慢那半拍啊？',4.61,'一边摇头一边试着说完，最后几个字气息断续',at=.42),span=6.75,fx=[[.03,'cloth',.35]],music='loss',tag='慢半拍')
detail('take',1.85,[[.43,'cloth',.57],[.81,'ring3',.34],[1.24,'pocket',.71]],'loss')
shot('vault','needle',span=2.,fx=[[.70,'inject',.99],[1.39,'breath',.35]],close='snap')
blackout('again',1.92)
chapter=4
shot('repeat','awake2',span=3.15,fx=[[.52,'gasp',1.0],[1.18,'cloth',.47]],music='fan',wash='white',tag='第二次醒来')
shot('repeat','water',
    c('深呼吸。别怕，都结束了。来，喝口水。',4.19,'跟第一次一样温和，在他肩上轻拍',at=.59),
    span=5.10,fx=[[.16,'latch',.77],[1.44,'place',.83],[2.14,'pat',.7],[3.20,'water',.67]],music='fan')
shot('repeat','report',
    c('你一看见手上那道口子，就知道我在骗你了，对吧？',5.24,'等他缓过气，用熟人间的口吻问他'),
    c('后来目镜一断电，你看见许棠躺在地上，以为自己亲手杀了她。',5.97,'声音轻下来，观察他听到名字时的反应'),
    c('这一段也是测试。第二阶段，极端道德崩溃抗压测试。',5.51,'给出一个仿佛令人安心的解释'),
    c('上了战场，敌人的心理战有时候比子弹还要命。',4.81,'继续安抚，像给他上课'),
    c('真到了那一步，我得知道你还撑不撑得住。',4.37,'等他抬起头，才接着往下说'),
    c('恭喜你，全项 S+。',2.81,'笑着恭喜他，如释重负',spoken='恭喜你，全项艾斯加。'),
    c('这一次，欢迎来到真正的战场。',3.65,'特意放慢，仿佛第一次说这句话'),
    music='fan',tail=.44,tag='第二阶段')
shot('repeat','breathe',span=4.)
shot('repeat','cover',span=2.7)
detail('scar',2.30)
detail('pocket',4.05,[[2.44,'lighter',.35]],tag='衣袋')
shot('repeat','reply',h('明白了，长官。下一个目标是谁？',3.52,'沉稳克制，在长官后停一拍，再平静地问',at=2.2),span=5.9,close='snap',tag='下一次')
blackout('black',2.06)
add('end','credits')

# Sort in archive order at runtime. Each record can be read again
# without changing the ending, the route, or the suspension of player control.
FILES=[]
def record(key,stamp,source,title,excerpt,*voices):
    for j,take in enumerate(voices):
        take['uid']='rec_'+key+str(j)
        take['channel']='archive'
    FILES.append(dict(id=key,stamp=stamp,source=source,title=title,excerpt=excerpt,lines=voices))
record('leave','前一天  21:43','军方内线','研究员许棠带走了什么？',
       '军方偷偷拿士兵做脑机试验。周恪带女友许棠逃进避难实验室，自己在回去的路上被抓了。',
       c('许棠把试验名单带走了？',4.8,'先确认丢了哪些东西，等对方回答'),
       c('那摞同意书呢？上头可连一个兵的签名都没有。',7.8,'追问那摞纸的下落，压着火气'))
record('filter','02:11','指挥官严峥的命令','许棠的死讯是严峥编的',
       '港北那一仗是真的。军方用脑机接口让周恪把护卫队看成敌军，把他们的喊声听成杂音。',
       c('就说去接她的车晚了一步，许棠死了。',6.7,'像交代一件再寻常不过的事'),
       c('他要问谁开的枪，就说是北楼的队长。',6.7,'没等下属问就把答案给了他'))
record('captain','02:29','护卫队频道','孟川认出了老搭档',
       '北楼的队长孟川一直在保护许棠。他划伤周恪的左手，想让那道刀口提醒他，那一仗是真的。',
       line('du','枪口抬高！是周恪！',4.0,'向队员急喊，先让他们把枪口抬高'),
       line('du','他听不见咱们说话！快，把干扰器给我！',7.85,'在枪声里伸手要装备，最后几个字喊给身边的人'))
record('chair','02:31','指挥舱里的通话','周恪是怎么回到椅子上的？',
       '干扰器让周恪听清了那半句话。他还是杀了孟川。军方远程注射镇静剂，把他抬回指挥舱。',
       c('别洗他的记忆。万一伤了脑子，他这十年枪就白练了。',7.9,'发现手下准备动手，立即叫停'),
       c('等他醒了，就说刚才是场测试，许棠这个人是编出来的。',8.4,'略想一下，再把要告诉周恪的谎话说一遍'))
record('return','03:22','第二次行动前的通话','两趟走的都是七号仓',
       '周恪又回到了港北。许棠一直在喊他，直到卫兵扯断耳机线，他才听见那声「周半拍」。',
       c('换副目镜，让他把许棠看成穿黑甲的头目。',7.1,'交代技术员，黑甲两字放慢'),
       c('她手里不管拿着什么，都给我标成「引爆器」。',7.5,'说得很慢，确保技术员照做'))
record('lock','03:54','严峥给行动队的命令','为什么非得让周恪去？',
       '严峥要借周恪的手杀人灭口。目镜把许棠的打火机标成了引爆器。零点二秒后，周恪开了枪。',
       c('别炸门！一碰自毁锁，名单就传出去了。',5.9,'打断对方，制止炸门'),
       c('得周恪本人去扫虹膜。再说，换了别人，许棠肯从里面开门吗？',8.2,'放慢一些，交代两道门禁'),
       c('等他杀了许棠，你们进去，把名单和同意书拿回来。',5.25,'平铺直叙地安排后续行动'))
record('raw','02:18','北楼的现场录音','杂音里有人喊他的名字',
       '周恪没听清的那句话，北楼的录音机录下来了。',
       line('du','周恪！咱俩的手势，还记得吗？',5.4,'旧搭档在暴雨里追着他喊，急切地求回应'))
# No exposition cards after the final question. Menu-only material is opt-in.
CHAPTERS=[['港北','北楼值勤室'],['指挥舱','压力测试'],['水路','地下堡垒'],['密室','十吨门'],['指挥舱','下一次']]
RECORDS=[
    ['01','失约','她把手伸给我，叫我别松。我答应去接她。厨房那盏灯还等着我回去换。','home','farewell'],
    ['02','举枪','就隔了几步远，他枪拿得很稳。看清我的脸，枪口反倒抬起来了。','initial','holdfire'],
    ['03','刀口','左手，虎口往下一寸。北楼那人抓着我的手，刀就从这儿划过去。','inserts','reload'],
    ['04','黄漆','七号仓换了灯。风管上的黄漆偏偏还是缺了同一块。连刮痕都能照着做？','echo','corner_b'],
    ['05','外号','我没跟任何人提过「周半拍」。她给我起的，就因为我头一回没敢牵她。','heavy','wire'],
    ['06','它认得我','我带了炸药。还没从包里拿出来，那扇门就跟我说，欢迎回家。','vault','iris'],
    ['07','衣袋里的东西','掌心那道口子疼了一下。我把右手伸进口袋，拇指摸到了她常拨的那道棱。','inserts','pocket']
]
def full():
    return dict(cuts=CUTS,records=FILES,chapters=CHAPTERS,clues=RECORDS)
def takes():
    return [t for cut in CUTS+FILES for t in cut.get('lines',[]) if not t.get('hold')]
def compile_story():
    assert len({item['id'] for item in CUTS})==len(CUTS)
    assert [q['index'] for q in CUTS if q['kind']=='fight']==list(range(12))
    assert [q['index'] for q in CUTS if q['kind']=='operation']==list(range(14,20))
    assert Counter(t['id'] for t in CUTS if t['kind']=='job')==Counter(['roofs','skiff','gondola','bells','mirrors'])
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
