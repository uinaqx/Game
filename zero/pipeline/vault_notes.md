# 隔离门、避难实验室和道具特写

## 场景烘焙

在工程根目录使用 Godot 4.7.2 的兼容渲染器。运行游戏可直接使用随工程保存的资源。需要重新制作实验室和桌上合照时，先导入人物及家中场景，再按顺序执行以下命令。

```sh
godot --headless --path game --import --quit
godot --headless --path game --script ../pipeline/vault_bake.gd
godot --path game --resolution 624x528 --script ../pipeline/vault_photo.gd
godot --headless --path game --import --quit
```

- `vault_forms.gd` 使用米。每组机械零件独立烘焙环境遮蔽，结果存在顶点色的透明度通道。移动门扇、锁销和注射器各有独立轴心。
- `vault_dress.gd` 把门外维护管线、黑甲视野中的暗堡、诊疗和留宿设施、工作台物件合进所属批次。全部布景共 16 个网格批次。门、假墙和实验室按镜头切换可见性。
- `vault_contact.gd` 射线采样地面与工作台，合成一张 256 × 256 的双通道贴图 `vault_contact.res`。姿态变化时，角色和掉落步枪的阴影另行计算。
- `vault_bake.gd` 生成 `vault_set.scn` 与上述贴图。开发时可追加 `-- preview` 略过环境遮蔽重算。预览会覆盖场景，发布前请完整重烘一次。
- `vault_photo.gd` 用家中灯光、周恪和许棠的便服模型及同一枚打火机拍摄纸质照片。人物、服饰、打火机或家庭布景变更后可单独再拍。

## 动作和时序

`vault.gd` 从当前镜头时间计算步速、姿势和机械运动。枪口出火固定在 `trigger` 第 0.200 秒，弹道沿当时枪管朝向。重放按已过时间恢复战斗特效。未过滤的 `before` 片段展示同一段抬手动作和打火机。抱起许棠前，周恪先将体重移到前膝，左手在她颈下托稳。

`relic.gd` 与 `relic_hand.gd` 在生成几何时用毫米。镜头空间仍用米。`relic_skin.gd` 用十五个关节驱动分节方指，近景手模从许棠腕骨接管动作。门禁扫描采用主观视角，颈后芯片的位置与方头轮廓对应。火焰遵循世界向上方向，运动和余烟都使用分镜时钟。省电档省去雾气、地板倒影副本、部分细节和额外补光。

## 复核

```sh
godot --headless --path game --script ../tests/vault_check.gd
godot --headless --path game --script ../tests/relic_check.gd
godot --path game --resolution 1280x720 --script ../tests/vault_frames.gd -- /tmp/vault 2
godot --path game --resolution 390x844 --script ../tests/relic_check.gd -- /tmp/inserts habit,slash,reload,lighter,take,scar,pocket 0
```

检查覆盖枪口和受击点、抱颈支撑、扫描器画幅、火焰方向、接触高度、开盖拍点与跨镜头跳转。两条实拍命令只输出游戏相机画面。
