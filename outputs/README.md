# 烬月 · 墨海绘卷　万家灯火

**0.9.2 试玩版**　·　Windows x64 和桌面浏览器　·　单人离线

[前往 GitHub Release 下载 AshenMoon.exe](https://github.com/uinaqx/Game/releases/tag/v0.9.2-playtest)

探索和战斗时自动锁定鼠标，按 **V** 临时释放或重新锁定。暂停、打开舆图或留影时可自由使用光标。若浏览器需要一次用户操作，单击画面即可。

按 **T** 显示任务和下一站，**E** 切换听潮和写意。左右键分别轻击、重击，也可用数字 1、2。**Q** 在一至两段时消耗一段发动飞瀑，三段全满时发动万剑归潮。首次遇敌时有分步引导，可暂停跳过或重看。在游戏设置中可切换漫画和写实风格。

点下表中的文件，再点右上角的下载图标 **Download raw file**。只需选一种版本。

| 选择 | 默认私测版 | 去除旧录音版 | 打开方式 |
| --- | --- | --- | --- |
| 直接玩 | [AshenMoon.exe](AshenMoon.exe) | [EXE](original-only/AshenMoon.exe) | 双击启动，首次展开运行时需要一点时间。 |
| 经常玩 | [AshenMoon-Win64.zip](AshenMoon-Win64.zip) | [ZIP](original-only/AshenMoon-Win64.zip) | 完整解压，运行 `AshenMoon/AshenMoon.exe`。 |
| 浏览器试玩 | [烬月.html](烬月.html) | [HTML](original-only/烬月.html) | 保存到本地，用支持 WebGL 2 的 Chrome 或 Edge 打开。 |

Windows 构建未签名。两套 Windows 版共用本机存档，浏览器存档可以通过游戏内的旅程备份迁移。默认版与源工程保留原项目九段第三方录音，仅用于私人试玩。

![断桥初战与三段能量](AshenMoon-Guide.jpg)

## 工程与资料

[开发说明](../README.md)　·　[完整源码包](AshenMoon-Source.zip)　·　[Blender 联景工程](AshenMoon-World.blend)　·　[演示视频](AshenMoon-Interface.mp4)　·　[全部资料与测试记录](验证记录.md)　·　[SHA-256 清单](SHA256SUMS.txt)

需要整个工程时，可直接下载上面的源码包。GitHub 的 **Code → Download ZIP** 可能只包含大文件的 Git LFS 指针。若下载到的 EXE 只有一百多字节，请从上表进入文件页面单独下载。也可以安装 Git LFS 后拉取本分支的全部内容。

```sh
git lfs install
git clone --single-branch --branch ashen-moon-v0.9.2 https://github.com/uinaqx/Game.git
cd Game
git lfs pull
```

在 Windows 下载目录打开 PowerShell，运行 `Get-FileHash .\AshenMoon.exe -Algorithm SHA256`，将结果与清单中对应路径的值核对。若已拉取完整分支，可在 Git Bash 中运行 `cd outputs && sha256sum -c SHA256SUMS.txt` 校验所有 31 项。
