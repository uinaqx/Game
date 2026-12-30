# 真人跑步动捕和重定向

《零点二秒》的步态使用原工程提供的 CMU Graphics Lab Motion Capture Database，Subject 09，Trial 01。[09.asf](09.asf) 保存骨架与关节轴，[run01.amc](run01.amc) 保存每秒 120 帧的 148 帧动作。运行游戏时只加载预先生成的 [op_run.gd](../../game/cast/op_run.gd)。工程包中的原始数据和处理程序可离线使用。

The data used in this project was obtained from mocap.cs.cmu.edu. The database was created with funding from NSF EIA-0196217.

## 重新处理和校验

以下命令在含有 `game`、`pipeline` 和 `tests` 的目录执行，需要 Python 3、NumPy 和 Godot 4.7.2。第一条命令只检查现有数据。第二条会覆盖跑步采样表。

~~~sh
python pipeline/motion/capture.py --check
python pipeline/motion/capture.py
godot --headless --path game --script ../tests/stride_check.gd -- full
godot --headless --path game --script ../tests/operator_check.gd
~~~

[生成程序](capture.py) 按 ASF 局部关节轴求解每帧的世界位置，将实测前进方向对齐游戏的负 Z 轴，去除根节点的平均平移，保留骨盆的起伏和前后、左右偏移。与原工程一致，以从零起算的第 41 帧和第 85 帧对齐右、左脚接地，按半周镜像合并两侧样本。循环为 88 帧，原始周期约 0.733 秒。

`--check` 先把数据换回旧角色的 0.803 米腿长，重建原版 `work/runclip.js` 的 12 列。原版的 1056 个数值按行乘以一百万，四舍五入为小端 32 位有符号整数，再计算 SHA-256，与生成程序中的原始摘要比对。它还将新骨架的重建结果和当前 `op_run.gd` 逐字节比对。旧版 JS 和在线服务均无需参与重新生成。若用另一段表演换掉原始文件，应重新标注接地帧和周期，原版摘要也会不再匹配。

## 游戏中的应用

- [op_gait.gd](../../game/cast/op_gait.gd) 提供统一的步相时钟。输入局部水平速度，单位为米每秒。一个周期包含两次接地。采样表以右脚起始，角色接口按左脚 0、右脚 0.5 同步脚步声，内部补偿半周期。
- [op_stride.gd](../../game/cast/op_stride.gd) 对骨盆、胸、头和四肢曲线做周期三次插值。腿长为 0.448 加 0.442 米。摆动期重建大腿、小腿和足部俯仰。支撑期按实际行程和鞋底尺寸锁定足迹，踝关节绕足跟或脚尖转动。膝盖接近伸直时先求骨盆能达到的高度，避免脚底漂移。移动吊板上的足迹以吊板为参考系。
- [op_motion.gd](../../game/cast/op_motion.gd) 负责动作组合。空手跑步使用实测上臂和前臂，持刀手保留摆臂并让刀刃向外。跑动时步枪由双手一同支撑，手枪由右手保持低位。瞄准、换弹、格挡和冲撞保留下肢步相。步行、侧移、倒退、转身、冲刺和跳跃采用速度适配与手工动作层。09_01 本身记录的是向前跑步。
- [operator.gd](../../game/cast/operator.gd) 解算实际关节和装备位置。每帧先设置角色世界位置、朝向和 `locomotion`，再调用 `blend_step(dt)`、`pose`。镜头直接跳到指定时间点时可省略 `blend_step`，此时足迹不继承上一帧。实际位移和碰撞仍由游戏模拟决定。

~~~gdscript
const Gait = preload("res://cast/op_gait.gd")
var phase := 0.0

func animate(actor, velocity: Vector2, dt: float) -> void:
    phase = fposmod(phase + dt * Gait.cadence(velocity), 1.0)
    actor.locomotion(velocity, phase)
    actor.blend_step(dt)
    actor.pose("run" if velocity.length() > 0.12 else "idle", phase)
~~~

## 实机核对

[步态测试](../../tests/stride_check.gd) 在原速约 3.687 米每秒下，逐帧比较两侧肢段方向和解算后的真实骨骼。矢状面误差衡量前后摆动，三维误差还包括装备避让和脚底支撑宽度。它也检查九种角色、八向移动、持械、急停反向、原地转身及天台追逐全程。加上 `-- full` 会在 24、30、48、60、90 和 120 Hz 六种刷新率下验证急停、反向和原地转身。脚底漂移取足跟或脚尖连续接地时相邻两帧的最大位移，移动平台扣除承载面位移。测试还会读取高低精度靴子网格，逐帧变换鞋底顶点，检查穿地和悬空距离。旧 `operator_check.gd` 仍保留 2.60 米固定步长的兼容性压力测试。实机新步长请看 `stride_check.gd`。

[摄影棚脚本](../../tests/stride_gallery.gd) 需要图形显示。将最后的路径改为输出目录的绝对路径。第一条命令以同一机位按八分之一周期排列八个姿势。第二条生成 132 张每秒 60 帧的连续跟拍画面，地面固定刻度相隔半米。加上 `sprint` 可看持刀冲刺。

~~~sh
godot --path game --resolution 1920x324 --script ../tests/stride_gallery.gd -- "$PWD/stride-frames"
godot --path game --resolution 1024x576 --script ../tests/stride_gallery.gd -- "$PWD/run-frames" clip
~~~

`capture.png` 为原速空手跑姿。`reference.png` 在相同画面上，以角色肩和髋为起点，按动捕肢段方向和角色骨长画出实测参考线。青色为左侧，金色为右侧，白点为实际解算位置。另有正面、背面、持刀、持枪、侧移、倒退和慢走机位。
