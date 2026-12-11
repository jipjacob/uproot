<p align="center"><a href="../../README.md">English</a> · <b>简体中文</b> · <a href="README.zh-Hant.md">繁體中文</a> · <a href="README.ja.md">日本語</a> · <a href="README.ko.md">한국어</a> · <a href="README.de.md">Deutsch</a> · <a href="README.fr.md">Français</a> · <a href="README.es.md">Español</a> · <a href="README.pt-BR.md">Português (Brasil)</a> · <a href="README.it.md">Italiano</a> · <a href="README.nl.md">Nederlands</a> · <a href="README.pl.md">Polski</a> · <a href="README.ru.md">Русский</a> · <a href="README.tr.md">Türkçe</a></p>

<p align="center"><img src="../images/icon.png" alt="" width="128"></p>

<h1 align="center">Uproot</h1>

<p align="center">
  一款连残留文件一起清理的 Mac App 卸载工具。<br>
  原生支持 Apple 芯片，使用 Swift 编写。<br>
  <a href="https://github.com/jipjacob/uproot/releases/latest"><b>下载 Uproot</b></a> · 需要 macOS 26 或更高版本
</p>

把 App 拖到废纸篓，并不会清除它的设置、缓存和后台项目，这些内容仍会留在你的磁盘上。Uproot 会把 App 连同它留下的所有内容一起移除。

- 在移除任何内容之前，先展示找到的项目，由你决定移除哪些
- 只把项目移到废纸篓，绝不永久删除，并帮助你放回原处
- 能找到你很久以前已移除的 App 所留下的残留文件
- 可选的深度搜索，用于查找 App 放在资源库之外的内容：命令行工具、插件、以点开头的文件夹
- 会告诉你哪些内容它无法移除（例如 VPN 配置），以及该去哪里处理
- 通过访达移除需要管理员密码的 App
- 免费开源，无需账户，无跟踪，无网络访问
- 支持 14 种语言：英语、中文（简体和繁体）、日语、韩语、德语、法语、西班牙语、葡萄牙语（巴西）、意大利语、荷兰语、波兰语、俄语和土耳其语

Uproot 是原生 SwiftUI App。它可在 Apple 芯片 Mac 上运行，也可在装有 macOS 26 的 Intel Mac 上运行。

## 安装

1. 从[最新版本](https://github.com/jipjacob/uproot/releases/latest)下载 `Uproot-x.y.z.zip`。
2. 解压后，把 **Uproot** 拖到“**应用程序**”文件夹。
3. 打开 Uproot。macOS 会提示无法检查该 App 是否包含恶意软件，点按**完成**。
4. 打开**系统设置 → 隐私与安全性**，向下滚动，点按 Uproot 提示旁边的**仍要打开**，然后用密码或触控 ID 确认。
5. 再次打开 Uproot。它会请求**完全磁盘访问权限**并显示操作步骤。你也可以选择**以后**；Uproot 仍可使用，但会有一些残留文件留下。

第 3 步和第 4 步只需进行一次。macOS 之所以询问，是因为 Uproot 是免费的，没有使用付费的 Apple 开发者证书签名。Apple 在[打开来自未知开发者的 Mac App](https://support.apple.com/guide/mac-help/open-a-mac-app-from-an-unknown-developer-mh40616/mac)中对此作了说明。所有代码都在这里，你可以自行检查它做了什么。

### 为什么需要完全磁盘访问权限

macOS 会保护资源库的部分内容，例如其他 App 存放在沙盒容器中的数据。没有“完全磁盘访问权限”，macOS 不允许任何 App 移动这些内容，所以它们会被留下。Uproot 读取这些文件夹，只是为了找出属于你所选 App 的文件。

### 更新

下载新版本，并将其拖到“应用程序”文件夹，替换旧版本。你的历史记录会保留。macOS 可能会再次请求完全磁盘访问权限，请允许。

## 使用

**App** 会列出你 Mac 上的 App。选择一个，或从访达把 App 拖到窗口中。Uproot 会显示该 App 以及找到的所有相关文件，按类型分组并附上大小。取消勾选你想保留的项目，或使用**全选**，然后点按**移到废纸篓**。

**深度搜索**是工具栏中的一个按钮，默认关闭。开启后，Uproot 还会查找：

- 个人文件夹中以 App 名称命名的隐藏文件夹，例如 `~/.docker`，以及 `~/.config` 和 `/Users/Shared` 中的文件夹
- App 安装的插件，例如音频插件和偏好设置面板
- `/usr/local/bin` 中链接到该 App 的命令行工具
- App 的安装包放在 `/Library` 或 `/usr/local` 中的单个文件，依据安装器自带的清单读取

深度搜索新增的所有内容都标有**深度搜索**，且不会替你勾选。这些位置可能存放着你想保留的设置，或其他软件也在使用的文件，所以由你来选择。

**残留文件**会查找已不在你 Mac 上的 App 所留下的文件。这里不会替你勾选任何内容。每个条目都会显示其文件上次更改的时间：日期较近，说明仍有东西在使用它们。来自仍安装有另一个 App 的开发者的条目会单独列出，因为那个 App 可能仍在使用它们。

移除过内容之后，就会出现**历史记录**。它列出已移到废纸篓的内容，在清倒废纸篓之前，点按一下即可放回。需要管理员密码的项目是由访达移动的；请在废纸篓中用访达的**放回原处**来放回它们。历史记录会标出哪些是这类项目。

当某个 App 首次需要管理员密码时，macOS 会询问是否允许 Uproot 控制访达。Uproot 通过访达移动这些项目，而访达会要求你输入密码。

## Uproot 如何决定移除什么

靠猜测的卸载工具可能会移除错误的文件。Uproot 遵循固定的规则：

- 它只查看 App 存放数据的文件夹，例如 `~/Library/Caches`、`Preferences`、`Containers` 和 `Application Support`，并且只看其中直接包含的项目。你的文档绝不在范围之内。
- 当文件以 App 的 bundle 标识符命名，或带有 App 上显示的完全相同的名称时，才视为属于该 App。Uproot 不会按名称的一部分来匹配。
- Apple 自己的 App 以及任何名为 `com.apple.*` 的内容绝不会被移除。
- 当另一个已安装的 App 可能拥有某个文件时，该文件会被保留，或以未勾选的状态显示并附上原因。
- App 内嵌但并非自己编写的辅助程序（例如捆绑的 Python 或更新程序）不计算在内：无论这些软件还安装在别处的什么位置，它们的文件都属于那个软件。
- 先处理 App 本身。如果 macOS 拒绝移动它，它的数据就保持原样。
- 没有任何会永久删除的代码。一切都会移到废纸篓。

## Uproot 不会触碰的内容

当 Uproot 发现你正在移除的 App 有下列情况时，会告诉你，并为你打开相应的位置：

- App 添加的 VPN 和网络过滤器配置。macOS 把所有 App 的这类配置集中保存在一个受保护的文件中，所以请在“系统设置”的“VPN”中移除。
- App 在登录时启动的辅助程序。macOS 把它们列在“通用”›“登录项与扩展”中。
- 已经在运行的后台项目。它们的文件会移到废纸篓，但在你退出登录或重新启动之前，它们仍会继续运行。

下面这些内容，它绝不会触碰或读取：

- 你的钥匙串。App 可能把密码或令牌存放在那里；请在“钥匙串访问”中查找该 App 的名称。
- 你自己文件中的文件夹，例如 App 在“文稿”中创建的文件夹。
- 安装器创建的文件夹；深度搜索只会提供安装器放置的单个文件，不会提供它的文件夹。

## 从源代码构建

你需要 Xcode 26 或更高版本。

```sh
git clone https://github.com/jipjacob/uproot.git
cd uproot
open Uproot.xcodeproj
```

选择 **Uproot** scheme 并运行。项目文件由 `project.yml` 通过 [XcodeGen](https://github.com/yonaskolb/XcodeGen) 生成；修改它之后，请运行 `xcodegen generate`。

查找和移除文件的规则位于 `UprootCore` 软件包中，并有各自的测试：

```sh
cd UprootCore
swift test                              # runs against a pretend Mac in a temporary folder
swift run uproot-scan --all             # read-only: what Uproot would offer to remove for each app
swift run uproot-scan --orphans         # read-only: the Leftovers list
```

翻译位于 `Localization/`，每种语言一个文件；`python3 scripts/make-strings.py` 会检查它们并写出字符串目录。`scripts/e2e.sh Uproot <folder>` 会让构建好的 App 针对一台模拟的 Mac 运行：它会扫描、移除并恢复一个虚拟 App。`scripts/release.sh <version>` 会构建用于发布的 zip。

**Uproot Lite** scheme 是沙盒版本，为可能推出的 Mac App Store 版本而保留。沙盒使它无法移动由安装包安装的 App 以及其他 App 的容器，所以不对外发布。

## 许可证

[MIT](../../LICENSE)
