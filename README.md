# typing-sheep 打字小羊

- **想直接用**：下载 [Windows 安装包](https://github.com/wousp112/typing-sheep/releases/latest/download/typing-sheep-windows.zip)或 [Mac 安装包](https://github.com/wousp112/typing-sheep/releases/latest/download/typing-sheep-mac.zip)，解压，打开里面的 `Sheep.exe` 或 `桌面小羊.app`。
- **有电脑版豆包**（Windows 电脑）：切到“豆包工作”，输入框下面选“本地电脑”，把这一句发给它，弹框就点“允许一次”：

  ```
  把 GitHub 上的 wousp112/typing-sheep 整个下到桌面，帮我跑起来，再建个桌面快捷方式
  ```

- **想让 AI 帮你做一只**（Windows 电脑）：在 AI 工具里选这个仓库里的 [`小羊`](小羊) 文件夹，照 [`三句话.md`](三句话.md) 一句一句发，做完一句再发下一句。

![小羊坐在桌面上，跟着打字敲键盘，毛越来越长，剪毛，戴上围巾，被拎起来甩](docs/demo.gif)

住在电脑桌面上的小羊。你打字，它跟着敲键盘，毛越长越长，长够了就能剪。

## 三步装好

1. 下载压缩包：Windows 下 [`typing-sheep-windows.zip`](https://github.com/wousp112/typing-sheep/releases/latest/download/typing-sheep-windows.zip)，Mac 下 [`typing-sheep-mac.zip`](https://github.com/wousp112/typing-sheep/releases/latest/download/typing-sheep-mac.zip)
2. 解压
3. 双击 `Sheep.exe`（Windows）或 `桌面小羊.app`（Mac）

程序没有买签名证书，第一次打开会被系统拦一下。

**Windows** 出现“Windows 已保护你的电脑”时，点“更多信息”，再点“仍要运行”。如果电脑开着“智能应用控制”，它会直接挡住没有签名的程序，也不能单独放行某一个。[微软的说明](https://support.microsoft.com/zh-cn/windows/285ea03d-fa88-4d56-882e-6698afdb7003)

**Mac** 先双击一次，会提示打不开，关掉提示。打开“系统设置”，点“隐私与安全性”，往下滚到“安全性”，点“仍要打开”，再输一次开机密码。这个按钮在双击之后大约一小时内才有。以后双击就能开。[苹果的说明](https://support.apple.com/zh-cn/102445)

## 能玩什么

| 做什么 | 它会怎样 |
|:--|:--|
| 在任何地方打字 | 两只爪子跟着敲，毛慢慢长。敲约 6,000 下长到最长 |
| 鼠标在它头上来回动 | 毛陷下去，“咩”一声 |
| 按住拖走 | 吊在鼠标底下甩，松手抖一抖毛 |
| 在某个窗口的顶边松手 | 坐在窗口上，跟着窗口走。窗口关了就掉下来 |
| 右键，“剪毛” | 整张毛掉下来，织成围巾戴上。敲约 1,700 下以后才能剪，剪了不能反悔 |
| 半夜 0 点到 5 点还开着 | 问一句“还不睡？”，然后数羊，第一只跳过去时轻轻“咩”一声 |
| 右键，“睡觉去” | 退出。毛有多长会记住 |

右键还能调大小、关声音。

## 它知道什么

- 不联网。代码里没有任何网络请求
- 只数敲了多少下，不知道敲的是哪个键，也没有装键盘钩子。Mac 读的是系统给的按键总数，Windows 读的是“上一次有人动键盘鼠标是什么时候”
- 为了能坐到窗口上，它会问系统每个窗口在哪、多大。不读窗口标题和内容
- 存在电脑上的只有：敲了多少下、坐在哪、多大、出不出声、有没有围巾。Windows 存在 `%APPDATA%\DesktopSheep2.txt`，Mac 存在系统的偏好设置里（`local.desktop.sheep`）

## 大小和要求

| | 下载 | 装好 | 要求 |
|:--|:--|:--|:--|
| Windows | 51 MB | 53 MB | Windows 10 或 11，不用装别的 |
| Mac | 52 MB | 55 MB | macOS 13 以上，苹果芯片和 Intel 都能装 |

不动的时候大约占一个核的 1%，内存 Windows 约 70 MB，Mac 约 23 MB。

## 让 AI 帮你做一只

不想用现成的，可以让 AI 工具在你自己的 Windows 电脑上做一只简单版。把这个仓库下载到桌面，让 AI 打开里面的 [`小羊`](小羊) 文件夹，照 [`三句话.md`](三句话.md) 一句一句发。只想下这一部分，用 [`typing-sheep-diy.zip`](https://github.com/wousp112/typing-sheep/releases/latest/download/typing-sheep-diy.zip)，内容一样。

用真豆包试过一次（2026-12-23，豆包电脑版，“豆包工作”里的本地电脑模式，Windows Server 2022 云电脑）。三句话都是一次做成，没有补话，用时 5 分 46 秒、5 分 53 秒、6 分 44 秒。编译和自测时它会弹框问，要点“允许一次”，三句一共点了 5 次。Windows 11 和别的豆包版本没试过。

## 从源码编

- Windows：双击 `windows/build.bat`。用的是系统自带的编译器
- Mac：先装 Xcode 命令行工具（`xcode-select --install`），再运行 `zsh mac/build.sh`

## 试过和没试过的

Windows 安装包在 Windows Server 2025 上真跑过，包括 125%、150% 缩放和两块屏幕。Windows 10、11 的家用电脑还没试过，开着“智能应用控制”会怎样也没试过。上面让豆包装的那一句，2026-12-24 用真豆包试过两遍，都装成了，扣掉等人点“允许一次”的时间，都是 2 分 40 秒左右。也是在 Windows Server 2022 云电脑上试的。Mac 只在一台 M4 上测过，Intel 那一份是在同一台上转译跑的。

## 素材和许可

小羊的样子是自己写代码建模、渲染出来的，噗和剪毛的声音是用代码合成的。没有用别人的图和模型。羊叫是一只真小羊羔的录音：[Lamb and Mother](https://freesound.org/people/swiftoid/sounds/182509/)，swiftoid 录的，[CC0](https://creativecommons.org/publicdomain/zero/1.0/)，作者放弃了版权。我们只剪短、降噪、调了音量。数字和气泡里的字用的是思源黑体（Noto Sans SC，SIL OFL 1.1），已经画成图，包里没有字体文件。

渲染时用了 [three.js](https://github.com/mrdoob/three.js)（MIT），程序里不带它。

代码用 [MIT 许可](LICENSE)，可以商用。

图和其他声音用[另一份许可](LICENSE-ART.md)：可以自己用、可以改、可以免费分享，不许拿去卖。安装包里带着图和声音，所以安装包也不能卖。
