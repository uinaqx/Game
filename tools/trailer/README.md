# 万家灯火　实机短片

成片 60 秒，24 帧每秒。镜头由游戏的实际模型、骨骼、披风、光影、对白和战斗系统绘制。脚本选取不同地点的测试进度并调度相机，部分镜头隐藏 HUD。没有使用外部游戏画面。片尾标题由浏览器排印。

## 重新拍摄

安装根目录的 Node 依赖，准备支持 WebGL 2 的 Chromium 或 Chrome、Python 3.12、NumPy、SciPy、FFmpeg 与 ffprobe。FFmpeg 需要支持 libx264、AAC 和 Opus。以下命令从工程根目录执行，使用 Bash。

```sh
npm ci
python work/build.py
export HTML="$PWD/outputs/烬月.html"
export CHROME=/usr/bin/chromium
export WIDTH=1600 HEIGHT=900 DETAIL=1
export FILM_DIR="$(mktemp -d)"
node tests/run.cjs tools/trailer/shoot.cjs
OPENBLAS_NUM_THREADS=1 python tools/trailer/mix.py "$FILM_DIR"
python tools/trailer/captions.py "$FILM_DIR"
```

- `shoot.cjs` 用同一时间线和物理步长绘制 1,440 帧 JPEG，写入声音事件和剪辑记录 `sound.json`。在软件渲染设备上可能耗时数小时。使用 `EVERY=24` 可每秒取一张构图样片。中途中断时保留目录，使用相同版本、宽高、画质与环境变量重跑。修改场景或时序后请换空目录。
- `mix.py` 从工程内取角色对白、乐曲与程序合成的音色，按镜头时间绘制 48 kHz 立体声母带，输出 1600×900 的 H.264 和 AAC。可先用 `--audio-only` 单独试听。成片没有混入原工程的九段参考录音。
- `captions.py` 校验七段对白的起止顺序和片长，导出中文与英文 SRT。视频已带中文字幕。播放英文字幕时，可把外置字幕放在画面上方。
- 本次短片拍摄于私测开发中期，选取地表王国和沉鲸列岛。游戏终版的索海、寻踪和飞行玩法另见实机图册。改版后重拍的粒子、动作细节、字形和光照可能有差异。

## 便于传看的 720p 版本

```sh
ffmpeg -v error -xerror -threads 2 -i outputs/AshenMoon-Teaser.mp4 \
  -vf 'scale=-2:720:flags=lanczos,format=yuv420p' \
  -c:v libx264 -preset fast -crf 20 -maxrate 6000k -bufsize 12000k \
  -threads 2 -c:a copy -movflags +faststart outputs/AshenMoon-Teaser-720p.mp4
```

保留高码率源片供后续剪辑。实机画面展示、引导玩家和素材许可说明还需按实际发行平台的规则分别核对。

## 界面实测

```sh
export CAPTURES="$(mktemp -d)"
HTML=outputs/烬月.html WIDTH=1600 HEIGHT=900 DETAIL=1 node tests/run.cjs tools/showcase/screens.cjs
node tools/showcase/sheet.cjs
```

脚本从未写入进度的浏览器资料开始，通过常用按键进入落日岬、舆图、暂停、战斗指引和手记。界面对照由同一次采集的四张完整游戏画面组成，不替换任何界面元素。
