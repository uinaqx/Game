# 烬月 · 从落日岬到月下留影

成片 `outputs/AshenMoon-Interface.mp4` 长 24 秒，1280×720，每秒 24 帧。镜头来自单文件游戏 `outputs/烬月.html`。主菜单后跳过开场过场与地名题签，从落日岬开始记录操作。

| 片中时间 | 画面和操作 |
| --- | --- |
| 0–1.75 秒 | 在主菜单用方向键移动朱砂选条，按回车踏入王国。 |
| 1.75–4.92 秒 | 在落日岬按住 F1 展开操作说明，松手收起，再向前走。 |
| 4.92–9.92 秒 | 按 Tab 打开舆图，定位目标、标记岛屿、切换海域并查看图例。 |
| 9.92–13.50 秒 | 从暂停菜单打开指引，按 E 切换章节。 |
| 13.50–19.46 秒 | 打开旅人手记，点选旧史，按右方向键翻两页。 |
| 19.46–24 秒 | 按 O 进入留影，展开工具、打开构图线、改换月色，收起界面并拉远镜头。 |

## 拍摄方式

`capture.cjs` 在独立的 Chromium 测试会话中发送键盘和鼠标输入，校验界面状态、字体与资源加载和 WebGL 错误。游戏按每步 1/120 秒推进，每五步取一帧。页面动画依照浏览器的动画曲线逐帧取样。暂停时底图保持游戏的暂停状态，翻页、印章和选条继续由游戏界面绘制。片中没有另加按键图层、解说字幕或后期镜头运动。离线逐帧拍摄不能衡量玩家设备的实时帧率。

`encode.py` 核对游戏文件的 SHA-256，直接解出该版本内置的 Ogg 乐曲和音效。配乐取自 `quietcourt` 的收尾乐段。按实测事件同步 `ink_ui` 的选中、翻页和标记音，同一帧连续退出时保留最后一次动作。风声、衣料、脚步和纸声按动作另行混入。混音为 48 kHz 双声道，未使用旧版 MP3 录音。

## 复拍

需要 Node.js 22.12 或更新版本、工程依赖 `playwright-core`、支持 WebGL 2 的 Chromium 或 Chrome、Python 3.10 或更新版本、NumPy，以及支持 Ogg、libx264 和 AAC 的 FFmpeg 与 ffprobe。下列 Bash 命令从工程根目录执行。若游戏和依赖已准备好，可跳过前两行。

```sh
npm ci
python3 work/build.py
export HTML="$PWD/outputs/烬月.html" WIDTH=1280 HEIGHT=720 DETAIL=1
export CAPTURES="$(mktemp -d)"
node tests/run.cjs tools/interaction/capture.cjs
OPENBLAS_NUM_THREADS=1 python3 tools/interaction/encode.py "$CAPTURES"
```

- 可通过环境变量 `CHROME` 指定浏览器路径。测试只监听本机回环地址。拍摄目录需预留约 500 MB。软件渲染可能较慢。
- 拍摄目录保存 576 张 JPEG、版本信息 `take.json`、操作和声音事件 `cues.json` 及混音 `mix.wav`。若拍摄中断，用相同游戏、脚本、画质与拍摄目录重跑，已有完整帧可复用。更换脚本或重新拍摄时请换空目录。
- 想先检查操作流程，可在独立空目录中运行 `PROOF=1 WIDTH=640 HEIGHT=360 DETAIL=0 node tests/run.cjs tools/interaction/capture.cjs`。抽帧模式只保留关键画面，使用 `python3 tools/interaction/encode.py "$CAPTURES" --audio-only` 可试听。
- 输出到其他位置时，给编码命令添加 `--output 路径.mp4`。若用自定义游戏路径拍摄，还需传入 `--html "$HTML"`。脚本在移动成片前检查双轨时长、帧数、分辨率和音频规格，再把整段视频解码一次。
