# Godot Web 导出模板

本工程使用 Godot 4.7.2 的 Compatibility 渲染器和单线程 WebAssembly。模板来自官方源码发行包，版本哈希为 `ed1daf0bf001b61586d9930840f2f1394092c079`。自定义构建标识为 `post8`。

## 使用现成模板

在 Godot 的 Web 导出预设中，关闭线程和 GDExtension，选择 `pipeline/post8-web.zip` 作为自定义发布模板。模板 ZIP 是构建工具的输入文件。上传到 Toy 时使用项目专用打包程序生成的成品 ZIP。

## 从源码重建

在 Linux 下准备 curl、Python 3.12、SCons 4.11.1 和 Emscripten 4.0.11。在已加载 emsdk 环境的 shell 中运行下列命令，最后一个路径用于保存下载的引擎源码和构建结果。建议单独使用一个空目录。

```sh
python pipeline/engine_build.py "$HOME/post8-engine" --jobs 3
```

脚本会从 Godot 官方 GitHub 发布页下载 4.7.2 源码，并与该版本公布的 SHA-512 核对。所有代码调整只发生在工作目录内的引擎副本中。模板生成在 `$HOME/post8-engine/web_nothreads_release.zip`。重建后将模板复制到 `pipeline/post8-web.zip`。脚本不会安装或替换系统模板。源码压缩包只包含上游提交编号，编译期间 Git 可能提示缺少完整的提交记录，构建系统会将时间戳设为 0。

## 功能范围

网页端使用 [post_sound_web.py](post_sound_web.py) 处理引擎自带的 Web Audio 播放器。场景间延续的配乐可以共用音频缓冲区。已经播放的音轨再次收到恢复请求时延续原进度，每次真正暂停时才冻结播放位置。重新播放时保留音高，并断开前一个播放节点的结束回调。

在工程根目录运行 `node tests/web_audio.cjs` 可用可控时钟检查已经导出的播放器。运行 `node tests/web.cjs ending` 会在 Chromium 里读入结尾进度，检查最后一句之前的静音、打火机声和片尾曲起点。

导出脚本将 IndexedDB 的数据库名绑定到当前游戏的存档键。同一来源上的不同部署使用独立的备用存档和着色器缓存。文件系统内部仍挂载到 `/userfs`。已有的 localStorage 主存档使用原来的键名，读取顺序不变。旧版只存在共享 IndexedDB 里的备份无法确定来源，升级后保留原数据，不自动导入其他路径。

- 保留 GLES3、3D 场景、蒙皮网格、着色器、SubViewport、画布控件、GDScript、ICU、HarfBuzz、FreeType、PNG、WebP 和 Ogg Vorbis。SVG 由编辑器预先导入。
- 关闭 XR、导航、物理服务器、高级 GUI 控件、多用户网络模块、动态扩展和未用的导入器。角色移动、碰撞和战斗区域由游戏脚本处理。
- 引擎原有的 JavaScript 选项同时控制整套页面桥接。脚本保留 SDK 调用和存档需要的 get_interface，单独移除字符串求值、外跳和下载功能，并在链接时禁止动态执行。
- 运行时需要 WebGL 2、支持 SIMD 和异常处理的 WebAssembly。单线程导出不依赖 SharedArrayBuffer、服务工作线程或跨源隔离响应头。
- 新增引擎模块、场景类或文件格式时，同时检查 engine_build.py 中的编译开关并重新导出，在目标 WebView 中复核输入、画面与声音。
