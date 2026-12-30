# 枪口与命中特效

[impact.gd](../game/combat/impact.gd) 只负责呈现。角色命中区、伤害和掩体阻挡由仿真决定。所有运动按传入的秒数推进，暂停与剧情逐帧定位共用这套时钟。

## 一发子弹的时序

1. 战斗开始时调用 `setup(quality, reduced)` 和 `survey(layout, scene)`，再以 `bind_actor(uid, rig)` 绑定每位角色。
2. 仿真的 `fx` 信号先排入开火和接触事件。紧随其后的 `shot(report)` 把武器、命中部位、表面法线和破甲状态附加到这一发。即使一次显示刷新合并了多次仿真，也分别保留每发的接触点。
3. 骨骼更新后调用 `mark(player, foes)` 和 `tick(dt)`。枪焰在后坐期间仍贴着枪管。残烟、弹迹和抛出的弹壳脱离枪身。遇到枪口穿过掩体，使用仿真退回到墙外的发射点。
4. 弹壳碰地时发出 `casing(at, strength)`。第一次反弹后再给一次较轻的触地声。重置时 `clear()` 同步清除队列、灯光、弹孔、弹壳和角色绑定。

剧情自行指定接触点时可以直接用 `fx("shot", muzzle, hit, tint)` 和 `fx("concrete", hit, muzzle)`。先执行 `tick(0.)` 生成事件，再执行 `tick(age)` 采样。倒放或跳转时清空并重放事件即可。

## 材质及画质预算

| 画质 | 同时可见的瞬时批次 | 短时点光 | 弹壳实例 | 静态命中贴花 |
| --- | ---: | ---: | ---: | ---: |
| 省电 | 8 | 0 | 5 | 8 |
| 标准 | 16 | 1 | 11 | 24 |
| 高 | 22 | 2 | 18 | 44 |

单个瞬时批次复用一份静态网格。粒子数量按画质裁剪。减弱动态时关闭点光，减少粒子、闪光强度和抛壳数。战斗预警与刀轨共用一个动态批次。三维弹壳各自旋转、反弹和停下，共享一个实例批次。另一个实例批次同时绘制弹孔、近地弹壳与脚底投影。鞋跟抬起时压暗区域移向鞋尖，摆动腿离地后逐渐消退。

标准和高档从场景 `Shell` 的前 `fixture_indices` 个索引读取静态掩体。表面查询最多容纳 12,288 个三角形。每次命中可沿射线和法线校正贴花，区分钢板、玻璃、混凝土、橡胶和湿地。省电档跳过三角形索引，使用掩体外形和材质信息。地面和靶场标记为 `exact` 的静态面可以直接留痕。普通外墙与天花板仅有近似碰撞体，默认只播放接触特效。移动靶的弹孔由靶场跟随靶面绘制。

## 核对

在工程目录执行。前两项检查批次、命中元数据、弹壳轨迹、贴花和实战事件。最后两项按固定时间导出受控机位。输出末尾可追加逗号分隔的帧号，按每秒 120 个采样点计算，与实际游戏帧率无关。

~~~sh
godot --headless --path game --script ../tests/impact_check.gd
godot --headless --path game --script ../tests/impact_live.gd
godot --path game --resolution 1152x648 --script ../pipeline/impact_reel.gd -- "$PWD/frames" rifle,pistol,shoulder,burst,brass 2
godot --path game --resolution 1152x648 --script ../pipeline/impact_reel.gd -- "$PWD/frames" steel,glass,concrete,skip,hit,head,armor,break 2 0,2,5,8,15,30,54
~~~

[impact_bake.gd](impact_bake.gd) 可离线再生单通道纹理。修改生成器后在工作副本中执行，重新导入再看图。

~~~sh
godot --headless --path game --script ../pipeline/impact_bake.gd
godot --headless --path game --import --quit
~~~
