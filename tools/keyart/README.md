# 《烬月 · 墨海绘卷》题图工作台

题图采用落日岬的实时镜头。七个导出目标中，六个场景各用自己的摄影机。四幅商店图与一幅游戏库封面在场景上绘制宣纸、浪纹与题字。另两份文件是无字横幅和透明标识。帧尺寸与文件清单见 [画幅说明](./画幅说明.txt)。

## 重绘

在工程根目录运行。需要 Node.js 22.12 以上、Python 3、项目锁定版本的 Playwright Core 和 Chromium。可通过环境变量 `CHROME` 指定 Chromium 可执行文件。以下示例采用 Bash。

```bash
npm ci
python work/build.py
export HTML="$PWD/outputs/烬月.html"
export CHROME=/usr/bin/chromium
kit="$(mktemp -d)"
export CAPTURES="$kit/test"
export WIDTH=462 HEIGHT=174
ART_PROOF=1 DETAIL=1 ART_PRESS="$kit/draft" node tests/run.cjs tools/keyart/render.cjs
```

先查看 `$kit/draft` 内的低分辨率构图。检查面具和朱月的轮廓、小图题字、木刻浪纹与透明标识。若需要调整，编辑 `sizes.cjs` 中对应的拍摄参数，再使用新空目录打样。正式出图和校验按以下顺序运行。

```bash
export ART_PRESS="$kit/plates"
DETAIL=2 node tests/run.cjs tools/keyart/render.cjs
node tools/keyart/check.cjs "$ART_PRESS"
node tools/keyart/proofs.cjs "$ART_PRESS"
python tools/keyart/package.py "$ART_PRESS" --output "$kit/AshenMoon-Artwork.zip"
```

- 生成器在独立浏览器配置内运行，一次只绘一幅，使用回环地址读取单文件版游戏。运行不会访问桌面版存档。使用软件渲染时请为高分辨率横幅预留时间。
- 场景采样、时钟、布料预热帧数与漂浮粒子种子存于 `scene.cjs`。相机取景点由头部关节和目标眼部画面坐标反解。游戏库横幅使用 3840 × 1240 原生离屏画面，其余场景用 2 或 3 倍边长超采样。驱动、浏览器和着色器版本会影响像素结果。
- 若出图中断，保留已经完成的画幅。设置 `ART_ONLY` 为逗号分隔的待补画幅名，使用原 `ART_PRESS` 重跑。可选名称为 `small,header,main,vertical,library,hero,logo`。同名画幅不会被覆盖。
- `check.cjs` 解码每一张 PNG 并逐像素检测有效区域、构图明暗分布、场景透明漏洞和标识边界。两件 SVG 的字形均为路径。检查输出的 `metrics.json` 同时用于打包时的 SHA-256 复核。
- `proofs.cjs` 在独立浏览器页生成尺寸校样与横幅叠图示意。校样只供内部查看。压缩包按白名单写入，逐件读回核验并拒绝覆盖已有文件。
- `glyphs.cjs` 只含本作六字题名所用轮廓。若更换原作字形，安装带 Brotli 支持的 fontTools，再运行 `python tools/keyart/outline.py`。许可文本见 `work/fonts/Title.LICENSE` 和 `work/fonts/Brush.LICENSE`。
