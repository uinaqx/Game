# 指挥舱、公寓与码头

[布景工程](cab_studio.blend) 用 Blender 4.3.2 制作，内含三个独立场景。打开后用右上角的场景菜单切换。文件包含 88 个可编辑网格、2 块内嵌预览屏、8 台参考相机和 18 盏灯，长度单位为米。

| 场景 | 可编辑的部件 |
| --- | --- |
| 指挥舱 | 分体式神经椅、旋锁与线束、扶手和托盘、压力表、数据柜、输液架、仪表屏、顶灯滑轨 |
| 公寓 | 餐桌与两碗番茄鸡蛋面、釉陶杯、果盘、风景画、书橱与座钟、厨房用具、旧灯泡、收音机、窗台绿植 |
| 码头 | 菜单背景的雨棚、双塔吊、吊索、桥梁、防火门、液压轨道、警示灯和远岸 |

人物和武器见 [角色工程](operator_cast.blend)。游戏中的雨丝、灯晕、湿地反光、景深、标牌、表情、动作和镜头调度在 Godot 中运行。Blender 相机与灯光用于布景预览，回写时只更新静态网格。在指挥舱场景把视口切到材质预览或渲染模式，可看到两块仪表屏的画面。预览贴图已打包，游戏中的读数光标与路线标记由镜头时钟驱动。

## 把 Blender 的修改带回游戏

先复制一份场景工程，将副本放到独立的工作目录。以下命令从包含 game 和 pipeline 的项目根目录执行。脚本在本机调用 Blender 与 Godot，可通过环境变量 BLENDER 和 GODOT 指定两个程序的位置。

1. 修改副本。为现有零件调整位置、尺寸、形状、顶点色或修改器。若要增加道具，可以在同一场景内复制一个零件再修改。
2. 保留场景和集合的自定义属性、网格物体的 group、四个材质槽与名为 Set tint 的面角颜色。材质顺序为灰漆、拉丝金属、软材、发光件。游戏按 finish 编号选择材质。Set tint 的 RGB 控制颜色，Alpha 用于区分木纹、釉面、织物与打孔皮革。每个原有绘制批次至少要留一块网格。
3. 保存 Blender 文件。备份原先的 game/shots/cab_home.res、cab_title.res 和 cab_wake.res。下面的命令会用副本中的布景替换这三份网格库。

~~~sh
python pipeline/cab_studio.py --apply --blend /path/to/my-set.blend
godot --headless --path game --script ../tests/cab_check.gd
~~~

两次醒来读取同一套指挥舱。改动座椅、头盔托盘或杯架后，在 [镜头脚本](../game/shots/cabin.gd) 同步调整角色落点与手腕目标。水杯、头盔和打火机本身来自 [道具库](../game/shots/relic.gd)。水杯模型的原点在杯底，动画的握点高于杯底 51 毫米。目镜从手上套到头部的前后两帧使用同一个网格和材质。可以在支持图形显示的电脑上抽取关键帧，检查手指接触位置与竖屏构图。

~~~sh
godot --path game --resolution 1280x720 --script ../tests/cab_frames.gd -- /path/to/frames awake,awake2,helmet,water .15,.31,.54,.94 1
godot --path game --resolution 390x844 --script ../tests/cab_frames.gd -- /path/to/phone fidget,dinner,cover,reply .18,.5,.92 1
~~~

## 用参数化脚本重建布景

[棚体与码头](../game/shots/cab_sets.gd)、[公寓](../game/shots/cab_apartment.gd)、[神经椅](../game/shots/cab_chair.gd)、[网格构造](../game/shots/cab_forge.gd)、[材质](../game/shots/cab_surface.gdshader) 和 [光线与天气](../game/shots/cab_air.gd) 都可直接编辑。重新生成会使用脚本中的数值，覆盖对应输出中的手工修改。建议为试验稿另存一份 Blender 文件。

~~~sh
godot --headless --path game --script ../pipeline/cab_bake.gd
python pipeline/cab_studio.py --make --blend /path/to/regenerated.blend
~~~

[网格烘焙](cab_bake.gd) 只写入游戏使用的三份网格库。[布景转换器](cab_studio.py) 借助 [Godot 读写脚本](cab_edit.gd) 在静态布景和 Blender 之间来回转换。游戏启动时直接使用现有网格库，缺少某个场景的库时也能在内存中按原始参数生成。

## 仪表屏和实机复核

[两块屏幕](cab_instruments.gd)共用一张 1024 × 1152 无损 WebP 图集。下半张航路图朝向严峥身后的舱壁，上半张监测图朝向座椅。[屏幕着色器](../game/shots/cab_screen.gdshader)按故事时间计算光标和目标圈。移动显示器时，让 cab_sets.gd 中的屏幕中心、朝向和座框保持一致。只改布景无须重画图集。

更新图集需有显示环境。第一行使用项目已有字体在 Godot 中绘图。第二行刷新贴图导入。第三行用实机界面、字幕和片中相机抽样。最后一行可保留所改镜头的手机竖版构图。

~~~sh
godot --path game --script ../pipeline/cab_instruments.gd
godot --headless --path game --editor --import
godot --path game --resolution 1280x720 --script ../tests/cab_story.gd -- /path/to/frames 1
godot --path game --resolution 390x844 --script ../tests/cab_story.gd -- /path/to/phone 0 title,explain,orders,kit,water
~~~
