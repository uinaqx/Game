# 《零点二秒》角色与装备

[operator_cast.blend](operator_cast.blend) 收录八套完整衣装和四件手持装备。游戏直接读取 `game/cast` 内的 Godot 网格。所有角色和装备均可离线重建。

- 方头、躯干和四肢以小倒角分出轮廓。肩、肘、手腕、膝盖和分节手指保留原有骨架，行动和持枪共用相同的握点。
- 周恪有外勤装和居家装，许棠有白色实验服和针织衫。严峥的藏蓝常服有肩章、领带和袖口饰带。孟川、巡防员与重装防卫分别使用不同的头部装备、肩甲和识别色。
- 只修改衣装时，运行 `python pipeline/operator_bake.py --wardrobe-only`，保留现有的枪械和其他手持装备。造型基元由 [blocks.py](blocks.py) 生成。

## 编辑 Blender 工程

用 Blender 4.3 打开工程。默认摄影机展示正面，另有陈列背面、周恪右肩和许棠实验室装三个机位。每套服装和装备都有独立集合。打开骨架的显示开关，切到姿态模式即可检查袖口、手指和衣摆。展示姿势、整体缩放和陈列位置仅用于预览，实际游戏动作由 Godot 求解。

在网格编辑模式调整现有顶点，或编辑颜色层 `Pigment`。底色已包含织物、搭扣与面板之间的接触阴影。材质预览按 `Surface` 编号区分 16 类表面，包括尼龙、橡胶、金属、皮肤、针织、皮革、喷砂涂层和陶瓷等。修改表面类别时需保持每个三角形内的编号一致。导出按属性写入游戏，单独编辑 Blender 材质节点只影响预览。

网格属性 `Rest`、`BindNormal` 和 `BindPair` 分别记录静止形状、法线和双关节绑定。保留这些属性、对象自定义属性与三角拓扑。需要增加新结构时，编辑 [衣装造型](operator_bake.py) 或 [装备造型](operator_arms.py) 后再生成。以 `REF` 开头的头部供对照，采用中性表情。游戏中由 [face.py](face.py) 单独生成头部，表情和视线由独立着色器驱动。

从含 `game/` 和 `pipeline/` 的目录运行命令。推荐 Blender 4.3、Godot 4.7.2 和带 NumPy 的 Python。将工作副本另存后，可以这样导出编辑过的角色和装备。

~~~sh
blender -b pipeline/operator_cast.blend -t 1 --python-exit-code 1 --python pipeline/operator_stage.py -- --export --output ./edited
~~~

导出目录会包含八套完整衣装和四件装备。核对后把需要更新的文件复制到 `game/cast/`。简化网格由造型脚本单独生成，编辑完整网格后若改动轮廓，也要在脚本里同步调整简化版本。

## 从脚本重新生成

~~~sh
python pipeline/operator_bake.py --out ./generated
blender -b --factory-startup -t 1 --python-exit-code 1 --python pipeline/operator_stage.py -- --make --output ./generated/operator_cast.blend
~~~

第一条命令通过 [operator_pack.gd](operator_pack.gd) 生成 19 份资源，其中包括四套简化外勤装与三件简化手持武器。[operator_occlusion.py](operator_occlusion.py) 通过固定方向的深度采样离线计算近距离遮蔽。手臂预先张开，避免把腰带的阴影烙在前臂上。写出前衣装坐标以 1/16384 米为单位取整，骨权重按 1/2048 量化。第二条命令生成带分组、材质和参考头部的 Blender 工程。

## 动画和材质接口

[operator.gd](../game/cast/operator.gd) 的原点在双脚之间，局部负 Z 为前方，正 X 为角色右侧。加入场景树后调用 `setup(role, quality)`。角色键有 `hero`、`bare`、`civil`、`guard`、`heavy`、`chief`、`commander`、`doctor`、`home`。

- `weapon(kind)` 切换 `rifle`、`pistol`、`knife` 或 `none`。`shield(active)` 单独控制左手防护盾。
- `locomotion(local_velocity, cycle, compression, platform)` 接收局部 XZ 速度（米每秒）和完整步态相位，后两个参数可选。用 `cycle = fposmod(cycle + dt * Gait.cadence(local_velocity), 1.)` 更新步态，其中 `Gait` 预加载自 `res://cast/op_gait.gd`。左脚在 0、右脚在 0.5 接地。静止时传零向量。详见 [真人跑步动捕和重定向](motion/README.md)。
- `blend_step(dt)` 让下一次 `pose` 先混合动作目标，再求解手肘与膝盖。战斗可逐帧调用，剧情可直接采样。
- `pose(action, phase, amount, pitch, mouth)` 在指定相位更新全身。动作曲线见 [op_motion.gd](../game/cast/op_motion.gd)。`collapse` 的末帧与 `embraced` 的首帧衔接。
- `grip(left, world_transform, closure, pole)` 在 `pose` 前设定持物手的世界空间目标。目标正 Y 是拇指侧，负 Z 是手指伸出方向。可选的 `pole` 为肘部弯曲方向，使用世界坐标。用 `release_grip(left)` 清除。实际关节不超出手臂长度。`point(key)` 返回世界位置，`bones[key]` 保存局部变换。

[op_field.gdshader](../game/cast/op_field.gdshader) 用 27 个局部关节变换驱动网格。UV 第一分量的整数部分是主关节，0.25 的小数标记右食指，第二分量的整数与小数分别是第二关节和混合权重。运动时按关节局部半径补偿弯折处的收缩。`trigger` 让食指贴合扳机护圈。`omit_right_hand` 可在打火机特写中把右手交给独立手模。躯干、手、衣装和随身装备合用一个绘制表面，武器和盾各有独立表面。衣料和随身袋以骨骼变形近似，极端转身时可能有局部相交。

画质 0 使用简化外勤装和武器，关闭微织纹和关节体积补偿。画质 1 只简化巡防员、重装防卫及其武器，并按投影尺寸过滤织纹。画质 2 使用完整网格和近景颗粒、喷砂刷纹。所有档位都保留布料类别、顶点遮蔽与食指握持。

## 回归检查

~~~sh
godot --headless --path game --script ../tests/operator_finish.gd
godot --headless --path game --script ../tests/operator_arms.gd
godot --headless --path game --script ../tests/operator_check.gd
godot --path game --resolution 1536x864 --script ../tests/operator_proof.gd -- /path/to/frames
~~~

前三项分别检查衣装资源及画质切换、武器机械件及锚点、骨骼长度及动作衔接。最后一项需要图形显示。在输出目录后加 `shoulder webbing grip sidearm waist` 可只拍摄肩后、背囊、握枪和腰部细节。其余机位见 [operator_proof.gd](../tests/operator_proof.gd)。
