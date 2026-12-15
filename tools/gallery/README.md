# 烬月 · 墨海绘卷 ｜ 实机图录

`scenes.cjs` 固定了十六个取景时刻，`captions.cjs` 提供图录中的说明。游戏图像、界面、字幕和过场都来自实际运行的游戏。脚本使用独立的测试存档设置进度、服装、位置和战斗资源，预设回访玩家的成就记录，按物理步长输入操作并截取单帧。留影机位在游戏自身的取景器内设置。粒子、镜头震动与布料细节在重新采集时可能略有变化。

## 在本地制作

从工程根目录执行。使用与游戏测试相同的 Chromium、`playwright-core` 和 Python 3。打包会调用桌面构建环境中的 `sharp` 检查原图尺寸、亮度和细节。先设置 `HTML` 指向要采集的单文件版本。没有现成构建时，可用下列命令从当前源码生成。

```bash
mkdir -p ../scratch/gallery
python3 work/build.py --output ../scratch/gallery/edition.html
export HTML=../scratch/gallery/edition.html
```

以完整画布分辨率逐幅取景。

```bash
export WIDTH=1920 HEIGHT=1080 DETAIL=1
export CAPTURES=../scratch/gallery/edition
RESUME=1 node tests/run.cjs tools/gallery/capture.cjs
node tools/gallery/pack.cjs
```

`RESUME=1` 会比较每幅图片对应的游戏构建哈希、机位参数、渲染尺寸和画质。采集过程中产生的 JSON 记录留在临时目录。指定多个文件名时，用英文逗号连接，不带扩展名。

```bash
SELECT=03-Frost-Hart,10-Vixen node tests/run.cjs tools/gallery/capture.cjs
```

尝试不同镜头时，可用 `GALLERY_PLAN` 指向与 `scenes.cjs` 同结构的本地配置，预览应使用另一个目录。

```bash
WIDTH=640 HEIGHT=360 CAPTURES=../scratch/gallery/preview \
  node tests/run.cjs tools/gallery/capture.cjs
```

## 机位与交付

- 探索和战斗保留游戏 HUD，飞行使用脚本模拟方向输入。终结技在游戏内的实时运镜期间取帧。
- 留影沿用游戏的焦距、曝光和人物可见性开关。图录标题、序号、说明只存在于索引和缩略总览中。
- 打包前检查十六张图是否来自同一个游戏构建，再以本机内存路由仅加载包内文件，通过五种窗口宽度检查离线翻页、回绕、首尾跳转与返回。原版 JPG 按字节直接复制，完整性校验清单随册附上。
- 最终文件是 `outputs/AshenMoon-Gallery.zip`。解压后打开 `index.html` 浏览，`frames/` 保存原图，`Overview.jpg` 是整册预览。
