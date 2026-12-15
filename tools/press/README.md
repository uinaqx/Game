# 私测交付物的组装与复核

全部在本地执行。输出根目录为 `outputs`。脚本不需要商店或发行账户。

## 预览素材

先按同级的 `keyart`、`gallery`、`trailer` 和 `interaction` 各目录说明生成原始成果。保留原始归档与高码率片，再执行

```sh
python tools/press/pack.py
```

`AshenMoon-PressKit.zip` 直接包含四幅商店图、游戏库封面与横幅、标识、矢量字标、八张普通游玩界面的实机图、24 秒操作片、60 秒轻量预告及字幕。包内的两份预告字幕与 720p 预告使用同一文件名主干。英文稿用于评估内容和语气，英文字幕支持范围以实际游戏为准。测试录像使用预设操作，未上传到任何平台。

## 复现回归记录

需要 Python 3.12、Node.js、Chromium 和根目录的 Playwright Core 依赖。先重新生成两套可玩构建和桌面程序。以下示例假定 Linux 环境中的 `ELECTRON_RUNNER` 已指向同版本独立测试用的 Electron，且该运行时的 `resources/app.asar` 已替换为刚构建的游戏归档。只使用专门的临时运行时。环境需要图形显示服务。

```sh
set -eu
logs="$(mktemp -d)"
python tests/audit.py --save "$logs/rc3-metrics.json"
npm --prefix desktop test >"$logs/rc3-storage.log"
node tests/desktop.cjs >"$logs/rc3-desktop.log"
ALL_FOOTPATHS=1 SCENE_PIXELS=1 python tests/verify.py --logs "$logs/release-qa" --strict-ui all long-tides
NO_EXECUTE=1 python tests/verify.py --logs "$logs/release-alt" --strict-ui first-route
python tests/verify.py --html outputs/original-only/烬月.html --logs "$logs/clean-final" --strict-ui --clean-audio ship preferences systems audio audio-ui audio-score audio-air audio-levels
python tests/evidence.py "$logs"
```

`tests/evidence.py` 校对两份 HTML 的摘要、完整用例表、远征回放结算、4K 输出、路线覆盖和成对帧比较，写出 `AshenMoon-Checks.zip`。加 `--no-images` 可只保留文本。若受测机器另用 Blender 5.3.1 运行 `tests/models.py` 并把结果存为 `$logs/blender-audit.json`，会一并收录。首次发行候选另附隔离 Wine 桌面的实测截图。

## 核对总清单

```sh
python work/package.py
python tests/delivery.py --clean --write
python tests/delivery.py --clean
```

`--clean` 要求同时具备去除九段旧录音的独立构建。此处的“去除”只指可玩版本。来源工程仍含原有音效。交付校验需要 ffprobe，读取 Windows PE 头、逐项比对解压版和目录内容、核对媒体时长、字幕时序、源码及各包的 SHA-256，再记录额外的 Blender 总装、截图和验证说明。
