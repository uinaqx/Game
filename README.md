# 零点二秒 · 2.0.1

**[Windows 安装包](https://github.com/uinaqx/Game/releases/download/v2.0.1/ZeroPointTwo-2.0.1-Windows-Setup.zip)　·　[免安装 EXE](https://github.com/uinaqx/Game/releases/download/v2.0.1/ZeroPointTwo-2.0.1-Windows-x64.exe)　·　[全部下载与校验值](https://github.com/uinaqx/Game/releases/tag/v2.0.1)**

> 「周恪！白袖标，别开枪！是我，邵宁！」
>
> 「阿宁？你不是跟车去接许棠了吗？」

凌晨两点十七分，周恪接到许棠的死讯。等他一路追到货运机场，本该和许棠在一起的人，却从一架飞机底下钻了出来。

[![停机坪上，邵宁举手示意周恪放下枪](docs/zero/apron-200.png)](https://github.com/uinaqx/Game/releases/tag/v2.0.1)

### 第一次玩

- **从头追查许棠的下落**　选「开始行动」。训练场里向任意方向跑，按空格闪避。第一场实战用刀，打完去枪架选两把主武器。按 **V** 拔刀或收刀，滚轮只切枪。按 **L** 或持刀时按右键格挡。
- **直接玩救援战役**　选「小队行动 → 七号车 · 剧情」。从引航楼的同步狙击，到公路救援、空中掩护和渡场撤离，单人可以完成全部任务。独立战役不会覆盖主线存档。
- **同机双人**　Windows 版九处小队地面战场支持分屏。接一支手柄，进场按 **F2**。周恪用键鼠，邵宁用手柄。空中任务和其他剧情由一人操作。

| [消防梯下的车辆段](docs/zero/rail-200.jpg) | [快艇上的重机枪](docs/zero/boat-200.jpg) | [空中掩护七号车](docs/zero/overwatch-200.jpg) |
| --- | --- | --- |
| ![消防梯与车辆段](docs/zero/rail-200.jpg) | ![港内交火](docs/zero/boat-200.jpg) | ![光学视角下的车队](docs/zero/overwatch-200.jpg) |

### 2.0.1 的变化

**北楼车辆段黑墙修复**　已移除横穿轨道和车厢的消防梯远景，修正查验场、干船坞等入口的越界布景。单人和本机分屏均可直接沿用存档。已经下载过早期 2.0.1 的玩家，请重新下载并覆盖安装。

**玩家枪械伤害上调。** 与 2.0.0 相比，六种随身枪械的普通命中伤害提高 5%，爆头伤害提高 50%。两项独立计算。分屏两位玩家都生效，电脑队友和敌人的火力不变。艇载机枪和空中机炮伤害也提高 5%，火箭弹和近战伤害不变。

- **从吊台走进装卸井大厅**　离开吊台后，站在栈桥上就能看到大厅里的守卫。走进交火区和往回撤都不会再切场。这次新接通 7 条路线，主线 12 处步行进场都能直接走进战斗区。
- **在炮艇上观察两侧**　移动鼠标，镜头会跟着准星向四周小幅转动。飞机继续跟车，按住右键可以放大目标。

### 从 2.0.0 或 1.9.1 升级

退出游戏后覆盖安装即可沿用存档。安装版与免安装版共用同一份进度。初次启动默认全屏、精细画质、30 帧。按 **F11** 切换窗口，设置里可以单独调整人声音量。

2.0.1 内置 18 个角色的 414 条普通话录音。在 8 处剧情衔接中可以用 **A / D** 或滚轮翻看 14 页重绘漫画，按 **F** 跳过本段。新增的 21 句漫画对白与 1 句桥头提醒目前只显示字幕。

[操作与存档](zero/README.md) · [Godot 4.7.2 工程](zero/game/project.godot) · [本版改动与测试](zero/制作与校验.md) · [2.0.0 测试记录](docs/zero/checks-200.md) · [B 站 Toy](zero/B站发布说明.md) · [旧版 1.9.1 与行动图解](https://github.com/uinaqx/Game/releases/tag/v1.9.1) · [旧版 1.7.1](https://github.com/uinaqx/Game/releases/tag/v1.7.1)

---

# 烬月 · 墨海绘卷

**万家灯火**　｜　0.9.2 试玩版　｜　单人离线第三人称动作冒险

沉钟城的黄昏停了一刻，海上已经过了四十三年。过朱门，向北追索王印。回到落日岬往南走，渡船会带你去看那场黄昏之后，海上长出了怎样一座城。

## 开始游玩

[下载 0.9.2 Windows 试玩版](https://github.com/uinaqx/Game/releases/tag/v0.9.2-playtest)　·　[本次变更和验证记录](outputs/验证记录.md)

| 版本 | 打开方式 |
| --- | --- |
| [Windows x64 便携版](outputs/AshenMoon.exe) | 双击一次即可。启动器会在临时目录展开运行时，退出后清理。 |
| [Windows x64 解压版](outputs/AshenMoon-Win64.zip) | 完整解压，打开 `AshenMoon/AshenMoon.exe`。常玩建议选这版，启动时省去展开步骤。 |
| [单文件离线版](outputs/烬月.html) | 将文件保存到电脑，用支持 WebGL 2 的桌面版 Chrome 或 Edge 打开。 |

Windows 构建使用 Electron 45.7.0，未签名。无需安装 Node.js 或登录商店。Windows 包使用 Git LFS 储存，请在文件页面下载完整文件。源文件压缩包也附带一份可直接打开的 HTML。

初次游玩选「踏入王国」。经过朱门前可以先在左侧余火休息，右侧的蓝色光点是第一份手札。想先练习弹反可进入「习武场」。在游戏设置里选「旅人」能降低入门难度。

| 操作 | 键盘与鼠标 | 标准手柄 |
| --- | --- | --- |
| 释放或重新锁定鼠标 | V，进入探索与战斗时自动锁定 | — |
| 移动与转向 | WASD、鼠标或方向键 | 左、右摇杆 |
| 轻击、重击 | 左键或 1、右键或 2 | RB、十字键左 |
| 格挡与弹反、翻滚 | 空格或中键、Shift | LB、B |
| 飞瀑、终结技 | Q | RT |
| 目标指引，再按收起 | T | 十字键上 |
| 换式、切换目标 | E、B | 十字键下、右 |
| 月华招式 | Z、X、C | X、LT、按下右摇杆 |
| 交互、恢复 | R，优先交互 | A、Y |
| 舆图、暂停 | Tab、Esc | 视图键、菜单键 |
| 手记、留影 | N、O | 从暂停菜单进入 |
| 临时展开指引 | 按住 F1 | 按住左摇杆键 |

首战会随你的动作逐步提示，战斗中可暂停跳过或重看。命中、弹反或极限闪避可积攒三段终结能量。有一两段时按 Q 消耗一段发动「飞瀑」，不耗体力。满三段时按 Q 发动「万剑归潮」，耗尽三段。按 E 切换听潮与写意。

游戏设置可在漫画和写实两种画风间切换。若画面卡顿，可在「操作与辅助」打开帧率显示，查看实际帧率和渲染尺寸。

探索与战斗默认使用简洁界面。旅程、试炼、远征和飞行的进度分别保存。Windows 版使用 `%APPDATA%\AshenMoon\saves`，浏览器版使用本地存储。跨版本迁移前，先在原版中备份旅程，再到新版本「旅程存档」选空卷导入。浏览器本地存储可能跟随文件路径变化。

## 在墨海能做什么

- **走三片海域**　48 座岛、65 条桥路。取得王印，补齐两半通行符，听钟、折光，潜入索海寻找第八排失踪的学生。王钟有三种回答，索海另有两种收尾。
- **试一套自己的招式**　听潮与写意可在连段中换式。余火处可搭配 12 枚刻印，换上五种披风。习武场有六门基础课、三门进阶课和自由对练。
- **再战首领**　雾海猎场可单挑十位首领。异相猎场为每一位加入独立规则，可以连战十相。三王试炼在战间选择赐福。
- **出航与送信**　归潮远征包含九潮、今日潮汐和九十九潮。飞鸦急递有九条固定线、219 枚风环和每日特递，可与自己的最快飞行轨迹竞速。
- **留影与阅读**　八种生灵可收入寻踪册。藏卷阁收录 113 篇文字、24 段可重放过场、11 首配乐和 44 项本地功业。218 条对白配有离线合成的普通话语音和中英字幕。菜单以简体中文为主。

[玩家指南](distribution/游玩说明.txt)　·　[游玩与工程说明](游玩与工程说明.txt)　·　[素材与许可](distribution/第三方声明.txt)　·　[发行前检查](distribution/发行前核对.md)

## 从源码构建

在仓库根目录操作。复用已导出的模型和声音时，生成独立游戏只需要 Python 3.12 标准库。

```sh
python work/build.py
python tests/audit.py
python work/package.py
```

Windows 版本可在 Linux 构建。需要 Node.js 22.12 或更新版本、Python 3、curl 和带 amd64-unicode 目标的 NSIS。首次运行会下载固定版本的 Electron Windows x64 运行时并核对 SHA-256。详细参数见 [工程说明](work/README.txt)。

```sh
npm ci
npm ci --prefix desktop
npm --prefix desktop test
node desktop/build.mjs
```

标准私测包按项目原有配置保留九段第三方参考录音。以下构建会从可玩文件中排除这些录音，源码仍保留原件。两种构建的旅程存档格式相同。

```sh
python work/build.py --original-only --output outputs/original-only/烬月.html
node desktop/build.mjs --original-only
```

## 验证与维护

```sh
python tests/verify.py --strict-ui smoke controls
python tests/verify.py --strict-ui all
```

回归需要安装根目录 Node 依赖和本地 Chromium 或 Chrome。设置 `CHROME` 可以指定浏览器路径。默认将报告与实机截图写到 `outputs/tests/verify/`，每个用例使用独立浏览器资料。软件渲染下，光照、4K 留影和长流程测试会花较多时间。

| 工程位置 | 用途 |
| --- | --- |
| [work/](work/) | 游戏逻辑、界面、过场、贴图、字体和 13 个 Blender 工程 |
| [work/studio/](work/studio/) | 海域、角色、居民、赛道、道具、声音制作与导出 |
| [work/chapters/](work/chapters/) | 中文书页、台本及对白索引的原稿 |
| [desktop/](desktop/) | 桌面运行时、进度备份、启动器和 Windows 打包 |
| [tests/](tests/) | 地图和资源核对、动作与输入回放、画面与声音测试 |
| [tools/](tools/) | 预告、图册、题图、原声专辑与可选压缩工具 |

动捕来自 CMU Graphics Lab Motion Capture Database 的 09_01 序列。本构建未提交 Steam，未完成第三方素材的商业权利核验。发布前还需在原生 Windows、目标显卡、实体手柄和实际商店环境完成验收。

### 单独复核

```sh
ALL_FOOTPATHS=1 python tests/verify.py --logs outputs/tests/walks footpaths
python tests/verify.py --logs outputs/tests/marathon long-tides
NO_EXECUTE=1 python tests/verify.py --logs outputs/tests/missed first-route
```

第一条以解锁后的测试档沿实际导航走完 2,256 对岛屿起终点，另测封印条件。第二条以固定种子、两档难度和相同输入策略挑战九十九潮。第三条复跑新玩家从落日岬到白鹿的操作轨迹，验证错过处决窗口后不再冒出过期提示。需要 Bash，其他终端可先设置同名环境变量。

图册和预告的取景、拍摄方法在 [tools/gallery](tools/gallery/README.md) 和 [tools/trailer](tools/trailer/README.md)。[tools/keyart](tools/keyart/README.md) 包含多画幅构图参数和透明标识。[tools/album](tools/album/README.md) 从乐谱重新制作 11 首原声，附无损音频与离线播放器。

如果下载了完整的交付目录，运行 `python tests/delivery.py --clean` 可复核两个 Windows 版本、源工程、图册、音乐和影片校验值。该步骤需要 ffprobe，开发仓库不包含这些大文件。重新生成全部交付物后，可加 `--write` 更新清单。

### Blender 总装与商店预览

[三海联景](tools/worldstudio/README.md) 可以从游戏数据重建可编辑的世界总装。第 1 至 6 帧提供六个机位，另一个场景供核对岛名和路线。角色、动作、粒子与实时天气继续由游戏引擎驱动。制作演出和复核桥路时，可同时打开原游戏舆图。

```sh
blender -t 1 -b --factory-startup --python-exit-code 1 -P tools/worldstudio/world.py
blender -t 1 -b outputs/AshenMoon-World.blend --python-exit-code 1 -P tools/worldstudio/world.py -- --verify
```

五个早期工程使用 Blender 5.3 文件格式，八个扩展工程和世界总装使用 Blender 4.3 格式。使用 Blender 5.3.1 可以统一读取。以下检查只读入文件，核对网格和导出的资源。

```sh
blender -t 1 -b --factory-startup --disable-autoexec --python-exit-code 1 -P tests/models.py -- --save outputs/tests/models.json
```

[24 秒操作演示](tools/interaction/README.md) 记录真实按键、分帧渲染与声响。[中英商店文案草案](distribution/商店文案草案.md) 可在内部审阅。准备好题图、图录、操作片和两种预告后，运行 `python tools/press/pack.py` 可汇总商店预览资料。脚本只在本地组装，详见[素材包与回归记录](tools/press/README.md)。
