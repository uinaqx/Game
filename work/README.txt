烬月 · 墨海绘卷
ASHEN MOON    /    THE INK SEA

直接用 Chrome 或 Edge 打开 outputs/烬月.html，选「踏入王国」。浏览器需要 WebGL 2 和硬件加速。单文件版已装入模型、配乐、配音与音效，可以离线游玩。

光影与丁达尔效应

进入落日岬，在余火旁朝朱门和驮月鲸看，右上方的光束会随云隙慢慢移动。沿桥前进，留意门楣、树影和脚下的金纹。雾阶一带是银蓝色，绯叶林偏红，落日岬和王座用暖金色。
在主菜单、探索、战斗或俯瞰时按 H，可以随时关闭或恢复整套高级光影。打开「游戏设置」里的「丁达尔效应」选择关闭、柔和、标准或强烈。默认用标准，浏览器会记住选择。「流雾浓度」单独控制近地雾气。需要提高帧率时，先把「画面精度」调到「流畅」，仍可看到光束。
本次只改了光影渲染和相关设置，沿用游戏进度。旧版离线存档与文件路径、浏览器有关，替换前可先备份旧文件。

光影工程

work/lighting.js 在光源坐标中生成可移动的云隙。沿视线到最近表面之间分段采样，每个采样点查询方向光阴影。光束、地面亮斑、浮尘和角色材质共用光源与云隙坐标。余火、遗物和完美弹反的局部照明随位置与时间变化。远处超出阴影图的遮挡会逐渐减弱。
work/engine.js 负责深度引导的放大、接触阴影、湿石反射、描边和高光处理。流畅、精细、极致分别用 16、32、48 次体积采样。流畅档还会跳过屏幕空间接触阴影。work/realm.js 分别用主镜头、镜像镜头和光源的视锥剔除不可见物体。
只修改光影时，运行 python work/build.py 即可重新生成 outputs/烬月.html。运行 python work/package.py 会重新打包并核对解压后重建的文件。测试需要 Chrome、Node.js 和 playwright-core。
  node work/test.cjs check rays.cjs
  node work/test.cjs check bench.cjs
前者检查设置记忆、光束对遮挡的响应、画质与流雾组合、16 座岛、四个俯瞰机位和四场猎场战斗。后者在相同起点按批次测量每帧用时，毫秒数仅适用于本机测试场景。

沿着红月走

从落日岬的余火出发，过朱门，抬头看鲸背上的塔。巨鲸是会摆鳍和摆尾的空中景物。它背上的建筑、空中神社、悬石、廊桥是远景，不能登上去。可走的路和较低的桥栏连在一起，按 Tab 看舆图，在「俯瞰王国」里按空格换视角。
这版沿用了原来的岛屿、路径、战斗数值和存档格式。浏览器可能按本地路径隔离存档。想沿用原版进度，可先把旧游戏备份到别处，再把新版放回原来的位置，使用原文件名和原浏览器打开。
普通格挡用空格，翻滚用 Shift。黄光亮起时可以立即打断普攻弹反。右键或 E 发动特殊技，力气达到 70 点时自动强化。Q 在独立能量条蓄满时释放终结技。

美术和场景

角色的白色鸟面、眼缝、颊纹、头羽和左右肩甲是新的立体网格。披风上的弦月和星纹随布料一起运动。冷蓝、绯红、金青三个区域共享分色着色器，蓝黑描边按距离减淡。半色调网点、阴影排线、红月、云带和弹反放射线都在游戏内实时绘制。
work/Skywhale.blend 可编辑驮月鲸、悬空神社、朱门和悬石的原始网格。work/Kingdom.blend 内有场景布局和整套廊桥、古松、灯龛。动态的鲸和纸鹤由 work/inksea.js 在游戏内定位，翼尖、尾部和鳍的运动在 work/engine.js 中计算。角色胸甲和关节见 work/AshMoon.blend，头面及肩甲见 work/mask.py，披风纹样见 work/crest.py。
单独修改场景时，朱门、悬石和神社的位置在 Kingdom 中改，网格在 Skywhale 中改。编辑素材后分别保存。下面两条命令会重新生成网格数据和单文件。
  blender -b --factory-startup --python work/export_myth.py
  python work/build.py
若要从脚本重新塑形而非编辑现有模型，先备份手工修改，再按顺序用 Blender 后台运行 work/myth.py、work/prepare_myth.py、work/export_myth.py 和 work/kingdom.py。运行 work/forge.py 可重建带面具的主角及试炼场。分色、墨线、雾与动态天空在游戏中显示，Blender 文件用于修改造型。
work/print.css 管理菜单和战斗界面的纸墨样式。work/route.cjs 拍摄四个俯瞰点和六个地面视角，同时检查桥路与周围景物的距离。work/cover.cjs 预览封面、入场和两处猎场，work/inspect.cjs 预览近景和连击。

格挡、披风与场景更新

按住左键连击时直接按空格，不用先松开左键。五段普攻的起手、出招、命中停顿和收剑都能打断。架剑立即生效，停止后续挥砍，已经造成的伤害仍然保留。只剩零体力也能架剑。Shift 翻滚、右键或 E 特殊技、Q 终结技与原版一致。
完美弹反判定从命中前最多 600 毫秒（苦战）或 780 毫秒（旅人）开始。敌人起手比判定窗更短时，从起手就能弹反。可格挡攻击接触角色时，如果处于待机、攻击或普通格挡，额外保留约 65 毫秒让玩家补按。红圈和地面潮印必须躲开。
弹反瞬间镜头沿原有方向前推，向碰撞点偏转并随招式侧倾。定格 148 毫秒，随后在 250 毫秒内逐渐恢复正常速度。长按格挡错过完美判定后仍可抵消七成伤害，有较轻的推镜和约 116 毫秒的停顿。
主角的盔甲、头盔缨羽、护手、胫甲与披风重新建模。披风的肩部跟随身体，布面和两根飘带共用 289 个模拟点，随风、转身、急停、起跳、落地和弹反冲击运动。弦月纹样随布面一起变形。高速旋转时仍可能出现局部布料交叠。
另有祭坛的烛群和日轮、拱门的花窗和吊饰、桥梁上的镂空围栏、灯座和铺地嵌纹。仍是 16 座岛与 19 条桥路，原有探索记录及操作设置沿用同一套存档。
打开根目录下的 outputs/烬月.html 即可游玩。

跑步动作重制

跑步使用卡内基梅隆大学公开的 09_01 真人跑步动捕。根据角色的腿长和游戏中的移动速度，重新调整着地、蹬地、腾空和小腿回收。探索时全速仍是 8.67 米/秒。支撑脚跟随实际落点，身体随转向倾斜，空手与持剑手分别摆动。锁定敌人时，角色保持朝向，侧移和后退单独调整步幅。格挡与翻滚无需等到一步跑完。
旧版玩家请先备份旧 HTML，再用相同文件名和路径打开新版，尽量保留浏览器本地存档。

雾海异兽

主菜单进入「雾海猎场」可单独挑战四位首领，查看招式提示、再战和最佳用时。两档难度分别记录成绩。猎场和连续的「三王试炼」各自计分，主线存档会保留。

霜冠白鹿 · 凛　　低头急冲、横扫、上挑、冰棱与踏地。冰棱沿扇形向外生长，沿两道冰棱之间的夹角移动。
赤绡翼龙 · 弦　　收翼后俯冲，张口后扫出三道龙焰。金光俯冲可弹反，火圈要避开。
蚀日之王 · 晦　　保留人形与永夜阶段。注意回身追击，变身结束再释放终结技。
溟海之眼 · 朔　　八臂潮兽，半血进入逆潮。凝视后海面会出现依次引爆的青色潮印。

主线取得任意两件遗物后，在任何余火按 R，选择「挑战 · 溟海之眼」。该战斗携带主线的血量、强化和遗物，落败不损失现有残烬。首次获胜得到 380 残烬和「还潮」，每瓶余烬恢复量从 51 提升到 67。主菜单的单场猎场不发放主线奖励。
流雾会随视线深度、地势和风向变化，游戏设置中可调薄雾、标准、浓雾。战斗音效、配乐、对白均有独立音量。

开始游玩

用桌面版 Chrome 或 Edge 打开 outputs/烬月.html，点「踏入王国」。需要 WebGL 2 和浏览器硬件加速。游戏在本地运行，模型、音乐、对白都装在 HTML 里。无需安装 Blender 或启动服务器。
打开「三王试炼」可以直接练习战斗。试炼和王国分别保存进度。游戏适合横屏，按 F 全屏。M 静音，Esc 暂停。画面卡顿时在设置中将画面精度改为「流畅」。
游戏进度保存在浏览器的本地存储里，王国进度会在关键事件时记录。继续旅程时从上次点亮或休息的余火出发。浏览器可能按本地文件路径分开保存进度，请尽量用同一个浏览器和同一份 HTML。隐私模式、清除浏览器数据或移动文件可能导致读不到存档。

第一趟旅程

从落日岬沿桥北上到渡鸦庭。在东西两岸分别寻找凛和弦，顺序自由。两枚王印都在手里后，可以穿越双印王门，也能走坠星井或蔷薇殿的侧路。到达长明台后向北挑战晦。结局后还能回头收集遗漏的遗物。
王国由 16 座可以行走的岛屿和 19 条桥路组成。全图可遇到 31 名敌人，分布在 10 个岛屿据点和 5 支桥上巡逻队。巡逻队在舆图中标为交叉符号。队伍中每名敌人各有血量、硬直和动作，消灭整队后解锁通路。天际线上的部分高塔和远山是景观。Tab 打开舆图，红色虚线是尚未解封的通路。通过「俯瞰王国」查看实时远景，空格切换视角，Esc 返回舆图。
余火是自动激活的重生点，靠近按 R 可以补充生命和余烬，使用残烬提高生命或攻击。非战斗时可通过舆图传送。陨落时未花费的残烬留在原地，走近自动取回。再次陨落会丢失上次未取回的残烬。击败的守卫不会因休息刷新。
舆图上的蓝色菱形指示未取走的遗物。鲸骨灯塔、无名墓园、坠星井、蔷薇殿各藏着一件遗物。靠近发蓝光的祭坛按 R 拾取。

键鼠和手柄

移动　WASD / 左摇杆。探索时自动奔跑。鼠标、方向键或右摇杆转动镜头。V 切换鼠标锁定。遇敌自动锁定，战斗时 A、D 绕行。
轻击　鼠标左键或 J / R1。点按衔接，按住一次可以连出五击，最后一击腾空劈落。
重击　仅键盘 K。单独按为蓄势落击，穿插在不同轻击后会变成斜斩或拔刀。
特殊技　E 或鼠标右键 / R2。按下瞬间看血条下方的力气条，刻度标在 70%。
  未满 70 时向前横扫一次，最多消耗 16 点力气。够 70 时自动发动「飞瀑」，消耗 70 点。向左、向右各位移横扫一次，跃起后砸地，最后一击范围最大。基础伤害按 37、41、121 计算。可以随时格挡或翻滚取消后续伤害，已花掉的力气不返还。
终结技　Q / 方向键上。左下角的独立能量条开局为 0。攻击命中、完美弹反与极限闪避都能积攒能量。普通命中增加 6 点，完美弹反 17 点，极限闪避 9 点。升到 100 且锁定可攻击的敌人后按 Q 释放「万剑归潮」。能量一次清空，打断不退还。
  运镜开始后，角色升空，三圈共 64 把剑展开。角色穿过目标落到身后，镜头转到角色正面。剑阵集中落地时，范围内每个敌人只承受一次伤害。基础伤害 396，攻击强化与难度会影响实际伤害。此招有快速运镜和两次黑白闪光，可从「游戏设置」把「终结技闪光」设为「柔和」。
切换目标　T / 方向键右。群战优先留意最先出手的敌人，弹反可以接住未锁定敌人的来袭。
格挡　空格、G、L 或鼠标中键 / L1。金色十字出现后按下即可完美弹反。苦战难度判定窗最长 600 毫秒，旅人难度最长 780 毫秒。按住可持续普通格挡，抵消七成可格挡伤害。提前架招后可在金光出现时再按一次。架势条满后靠近按轻击或重击处决。
翻滚　Shift（左、右均可） / ○ 或 B。方向以按下瞬间为准，战斗中无方向后撤，探索中无方向前滚。红圈、影印需要翻滚或跑出范围。可以立即打断连续攻击、格挡、喝药、受击、处决和前一次翻滚。体力为零也能翻滚。已结算的伤害和已消耗的药瓶不会撤回。
回锋　敌人命中前 0.224 秒内发动翻滚，极限闪避后在约一秒内按轻击即可出招。翻滚中可提前按下轻击，体力为零也可以回锋。翻滚后半段按格挡能提前进入防御。
恢复　R / △ 或 Y。交互　R / × 或 A。靠近可互动的余火和遗物时，R 优先交互。舆图　Tab / Select。菜单使用方向键加 Enter 或方向键加 ×。
踏影　Z / □，消耗 20 月华。短暂无敌并突进拔刀。
潮生　X / L2，消耗 35 月华。向前释放远程弧光。
长夜尽　C / R3，消耗 100 月华。五段追击，旋身后落斩。
命中普通招式、完美弹反和极限闪避可以积攒月华。技能也能立刻切到格挡或翻滚，已花掉的月华不退还。

难度和敌人

默认难度「苦战」下，敌人主动追击、收招更快，能在近身时连续出手。新增的起手和追击包含快斩、回身斩、侧移突袭、延迟封锁、跳砸、外圈冲击和直线追击。地面出现红色预兆就准备翻滚。首领转阶段时会暂时封锁终结技，能量保留。可在设置里切换到「旅人」。
保留桥上 5 支双人巡队和各岛的原有小怪。主线的前两名人形首领已换成白鹿和翼龙，原来的剑士外形仍出现在普通遭遇中。

制作与修改

work/atelier.py 生成分层甲片、盔饰、饰扣、披风剪裁和刺绣。work/ruins.py 生成两张 Blender 场景的新增建筑和近景物件。这两个文件由 forge.py 和 kingdom.py 在建模时调用。
work/mantle.js 处理玩家披风约束、惯性、骨骼碰撞和布面法线。work/engine.js 将同一网格用于主视角、倒影和阴影。修改披风的静态几何时需保留 7 号布面与 8 号飘带材质槽，以及 atelier.py 的裁片坐标换算关系。披风采用身体与四肢的近似碰撞体，未计算全部布料自碰撞。
work/Bestiary.blend 包含白鹿、翼龙和溟海之眼的 93 个关节部件。work/beasts.py 可重新生成异兽模型与缓存，运行前请备份手工调整。work/fauna.js 控制野兽动作与元素特效，work/hunt.js 管理猎场、潮兽和支线奖励。work/stride.js 管理玩家步态、手脚落点及动作衔接。
work/AshMoon.blend 是角色零件和试炼场。work/Kingdom.blend 是连通王国的场景，使用共享网格实例。Blender 用于编辑三维模型与布局。实时倒影、天空、粒子、角色关节动画和弹反镜头在浏览器里运行，这两份 blend 文件只包含静态资产。
work/arts.js 控制动作曲线、关节、招式数据、腿部求解和斩击弧光。work/anim.js 控制移动和其他姿势。work/game.js 管理命中判定、战斗和弹反镜头。work/realm.js 管理桥路、角色位置、剧情、舆图和存档。work/engine.js 管理 WebGL 渲染。work/main.js 和 work/ui.html 管理界面与输入。
work/tempest.js 管理特殊技、剑阵、角色运镜与伤害时间点。work/squad.js 管理巡逻队、锁定、独立敌人和新招式。
work/audio.js 管理混音和特效。work/sound/fx_*.mp3 是本次提供的《绝区零》音效包的九段原始录音，用途依次为黄光 fx_cue、弹刀 fx_hit、轻击与闪避 fx_slash、撞击与落砸 fx_crush、潮生 fx_shot、强化特殊技 fx_ex、普通特殊技 fx_spark、终结技 fx_end 和菜单确认 fx_confirm。游戏运行时从原始文件中截取相应片段，分别调节起止点、速度与混音音量。若要对外发布，请确认相关素材授权。work/sound 中的 estuary、pursuit、coronation 分别是原创合成配乐《余潮》《逐猎》《蚀日加冕》。对白以 Windows 自带中文合成语音为底，做了变调、叠声和空间混响。字幕和角色见 work/lines.json。游戏可单独调节配乐和对白音量。
修改源码后，在解压根目录运行 python work/build.py 重建单文件游戏。打包只需 Python 3 的标准库，无需安装第三方包。

查看与修改跑步

用 Blender 打开 work/RunCycle.blend，按空格播放。时间线为 60 帧/秒，第 1 至 116 帧是四个原地跑步周期。14 个角色部件都有可编辑的动作曲线，披风形态键取自游戏内计算的 29 帧布料采样。游戏中还会根据方向、地形和移动速度实时调整动作。
游戏直接读取 work/runclip.js 和 work/stride.js。Blender 循环由游戏导出，用于检查和编辑动作。直接修改此预览不会自动写回网页。
如需重新处理原始动捕，安装 NumPy 后在工程根目录运行以下两条命令。
  python work/capture.py
  python work/build.py
如需根据当前网页重新生成 Blender 预览，先备份手工改过的 RunCycle.blend，然后使用下文的测试环境和 Blender 执行以下命令。
  node work/test.cjs run bake.cjs
  blender -b --factory-startup --python work/preview.py

动捕来源
CMU Graphics Lab Motion Capture Database · Subject 09 · Trial 01
  https://mocap.cs.cmu.edu/subjects/09/09.asf     → motion/09.asf
  https://mocap.cs.cmu.edu/subjects/09/09_01.amc  → motion/run01.amc
The data used in this project was obtained from mocap.cs.cmu.edu. The database was created with funding from NSF EIA-0196217.

模型与场景

对现有模型进行修改时保留对象名称、Pigment 顶点色和材质槽，编辑网格后保存，再按需执行以下命令。示例中的 blender 代表本机 Blender 可执行文件。
  blender -b work/AshMoon.blend --python work/export_scene.py
  blender -b work/Bestiary.blend --python work/export_scene.py
  blender -b work/Kingdom.blend --python work/export_kingdom.py
  python work/build.py
王国导出器支持现有链接实例的位移、等比缩放和绕竖轴旋转。岛屿和桥路的碰撞边界、余火及宝物的触发点按布局数据确定。改变拓扑或功能点位置时需同步调整 kingdom.py 和 realm.js。
需要重新生成基础模型才使用 forge.py 和 kingdom.py。这两份脚本会重新写入对应的 blend 文件和网格缓存，请先另存手工修改的模型。
  blender -b --factory-startup --python work/beasts.py
  blender -b --factory-startup --python work/forge.py
  blender -b --factory-startup --python work/kingdom.py
  python work/build.py
Blender 制作版本为 5.3.1。音频已附成品和对白原始 WAV。要重编配乐或调整语音后处理，安装 NumPy 和带 libopus 的 FFmpeg，运行 python work/score.py。Windows 下可选用 Windows PowerShell 5.1 运行 work/voices.ps1 重录对白，需要已安装 Huihui、Yaoyao 和 Kangkang 中文语音。

回归测试

测试需要 Node.js、playwright-core 和桌面 Chrome。每条命令在独立的临时浏览器环境中执行。
  node work/test.cjs run ui.cjs
  node work/test.cjs run combat.cjs
  node work/test.cjs run cancel.cjs
  node work/test.cjs run roll.cjs
  node work/test.cjs run parry.cjs
  node work/test.cjs run journey.cjs
  node work/test.cjs run qa.cjs
  node work/test.cjs run tempest.cjs
  node work/test.cjs run hunt.cjs
  node work/test.cjs run stress.cjs
  node work/test.cjs run tuning.cjs
  node work/test.cjs run locomotion.cjs
  node work/test.cjs run aegis.cjs
  node work/test.cjs run cloth.cjs
aegis 检查浏览器按住左键后用空格取消五段连击、零体力、两种难度、补按边界、格挡减伤和镜头回正。cloth 检查不同时间步下的布料长度、地面、腾空、急停、翻滚、特殊技、受击和倒地。
locomotion 检查直跑时脚掌是否滑动或穿地、有没有腾空、速度是否保持，以及急停、转向、格挡和翻滚。可选运行 node work/test.cjs run motiontrace.cjs 后再执行 python work/analyse.py，查看八种移动情形的关节和落脚数据。
hunt 验证单场战斗、主线支线和存档隔离。stress 逐一检查异兽招式与四场自动战斗。tuning 检查零体力回锋、终结技中断、九段录音与三档雾效。frames.cjs 可额外生成定点实机截图。
tempest 检查真实键鼠输入、音效触发、70 点力气分界、独立能量、剑雨结算、切换目标和桥边落点。前五组覆盖实际页面、动作打断、输入和弹反。journey 检查桥路、王印封锁、探索与战斗、收集、升级、传送、读档和结局。qa 检查三王试炼。手柄输入为模拟按键测试。
本次演示使用 work/clash.cjs。开篇用展示镜头拍摄落日岬、驮月鲸与角色，战斗用游戏内镜头，片尾为实时俯瞰视角。为了连续展示打断和弹反，脚本指定了敌人出招、开场站位和输入时间。无需开录制脚本即可正常游玩。Windows 下如需重新录制，确保 FFmpeg 已加入 PATH，运行以下两条命令。
  node work/test.cjs run clash.cjs
  ffmpeg -i work/clash.mp4 -f f32le -ar 48000 -ac 2 -i work/clash.f32 -map 0:v:0 -map 1:a:0 -c:v libx264 -crf 18 -maxrate 14M -bufsize 22M -pix_fmt yuv420p -af "volume=1.15,alimiter=limit=0.743:level=false:latency=true,afade=t=out:st=19.3:d=0.7" -c:a aac -b:a 192k -movflags +faststart outputs/烬月-墨海绘卷-实机.mp4
work/film.cjs 是此前雾海异兽实机剪辑的录制脚本，使用同一套渲染和战斗逻辑，在指定片段切换地点并设置战斗阶段与起始资源，用于展示招式。运行 node work/test.cjs run film.cjs 生成无声画面和双声道 48 kHz 浮点音轨，FFmpeg 合并示例如下。
  ffmpeg -i work/film.mp4 -f f32le -ar 48000 -ac 2 -i work/film.f32 -c:v copy -c:a aac -b:a 192k -af "alimiter=limit=0.89:level=false:latency=true,afade=t=out:st=27.74:d=2.26" outputs/实机剪辑.mp4

