# 角色头部与表演

`face.py` 生成四位具名角色的头部，调用 `face_hair.py` 梳理发型并生成头部装备。游戏直接载入已压缩的 `game/cast/face_*.res`。在安装了 NumPy 与 Godot 4.7 的环境中，从项目根目录运行下列命令可重建全部九份资源。

```sh
python pipeline/face.py
python tests/face_topology.py
godot --headless --path game --script ../tests/face_checks.gd
```

只更新周恪时可使用 `python pipeline/face.py --only hero`。若改动了发际线、帽壳或镜片轮廓，需同时检查相邻装备。Blender 编辑工程使用 `reference(role)` 生成中性参考头，预览里的虹膜和眉色为顶点色近似。

## 方块轮廓与表情

头部以颈部为原点，单位为毫米，正前方为 −Z。周恪的双眼位于 X = ±68、Y = 105、Z = −150.5。用 [blocks.py](blocks.py) 构造带小倒角的大平面。发束、耳朵、眼眶和眉毛单独建模。周恪留黑色偏分短发，许棠用琥珀色发夹固定栗色短发，严峥留银灰色高发，孟川有伤疤和耳机。巡防员和重装防卫各用独立的方形头盔。

具名角色的脸和头发共享一个网格表面。四级细节依次省去细小发束和接缝，保留表情控制点。护目镜、头盔和通信器能单独卸下。近景到远景的三角形数量如下，表内不计可拆装备。

| 角色 | 近景 | 中近景 | 中远景 | 远景 |
| --- | ---: | ---: | ---: | ---: |
| 周恪 | 2224 | 1516 | 1136 | 624 |
| 许棠 | 3048 | 2272 | 1336 | 804 |
| 严峥 | 2604 | 1768 | 1096 | 596 |
| 孟川 | 3172 | 2208 | 1108 | 580 |

`UV.x` 为部件编号，左右成对的五官用 `UV.y` 的正负区分。修改眼位要同步核对 `face.gdshader`、`op_motion.gd` 的瞄准点和近景镜头。表演控制眉形、眨眼、视线、泪痕和口型，使用局部坐标，让两次苏醒能在相同时间复现动作。

## 实机复核

以下命令需要图形设备。第一条保存多角色全景和情绪近景，第二条检查正面、转面、侧面、口型和眨眼，第三条检查省电档，最后一条统计引擎实际选择的 LOD 与绘制调用。

```sh
godot --path game --resolution 1700x820 --script ../tests/face_gallery.gd -- user://cast
godot --path game --resolution 1560x680 --script ../tests/face_study.gd -- user://faces bare,doctor,chief,commander shape,eyes,dialogue,grief 2
godot --path game --resolution 1560x680 --script ../tests/face_study.gd -- user://faces-low bare,doctor shape,grief 0
godot --path game --resolution 1280x720 --script ../tests/face_lod.gd
```
