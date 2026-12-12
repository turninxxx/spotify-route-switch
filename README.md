<img src="Resources/icon.png" width="88" alt="">

# Spotify 线路开关

在 Mac 菜单栏里为 Spotify 桌面版选择直连或代理，保留 Clash Verge Rev 的全局模式和已选节点。单击图标只打开菜单，选中另一条线路才会切换。

[下载 macOS 版](https://github.com/turninxxx/spotify-route-switch/releases/latest) · [Clash 配置片段](Config/spotify.js) · [从源码构建](#从源码构建)

| 菜单栏图标 | 线路 | Spotify 专用端口的出口 |
| --- | --- | --- |
| 音符 | 直连 | 本地网络 `DIRECT` |
| 地球 | 代理 | Clash 当前的 `GLOBAL` 选择 |
| 警告三角形 | 未连接 | 检查 Clash 和 Spotify 设置，点击「刷新状态」 |

**适用范围**　开关只控制经过本机专用端口的请求。实测音乐下载可以直连。部分 Spotify 后台连接会忽略应用内的代理设置，仍可能被 TUN 接管。图标显示的是专用端口的线路，不能保证进程的所有流量都使用该线路。

## 首次安装

准备好 macOS 13 或更高版本、Spotify 桌面版和 Clash Verge Rev。发行包包含 Apple 芯片和 Intel 两种架构，在 Apple 芯片 Mac 上测试过。当前版本使用 Clash Verge Rev 的本地控制套接字 `/var/tmp/verge/verge-mihomo.sock`，适配测试使用的内核为 mihomo 1.19.13。

### 1. 为 Clash 添加专用端口

1. 备份 Clash Verge Rev 的全局扩展脚本。确认端口 `17896`、监听器名 `spotify-local` 和策略组名 `SpotifyRoute` 未被占用。
2. 在 Clash Verge Rev 的「订阅」页打开全局扩展脚本编辑器。保留已有的 `main` 函数，将 [spotify.js](Config/spotify.js) 的全部内容追加到文件末尾。若编辑器为空，先写入以下函数。

   ```js
   function main(config) {
     return config;
   }
   ```

3. 保存并重新应用配置。确认原来的全局节点仍处于选中状态。请保持 Clash Verge Rev 运行。

脚本会添加一个仅监听 `127.0.0.1:17896` 的本地入口和一个隐藏的 `SpotifyRoute` 选择组。如果订阅没有显式定义 `GLOBAL`，脚本会根据原有节点和策略组创建它，避免两个组互相引用。使用自定义订阅时请核对全局选项。请勿将这个端口设为系统代理。

### 2. 配置 Spotify

在 Spotify 设置中找到「代理设置」，选择 **HTTP**，主机填 `127.0.0.1`，端口填 `17896`，用户名和密码留空，然后重启 Spotify。

如果开关仍提示未配置，完全退出 Spotify，备份 `~/Library/Application Support/Spotify/prefs`，检查下面两项。修改已有项时避免留下重复的键，保存后重新打开 Spotify。

```ini
network.proxy.mode=2
network.proxy.addr="127.0.0.1:17896@http"
```

### 3. 打开开关

解压发行包，把「Spotify 线路开关.app」移到「应用程序」后打开。应用只显示菜单栏图标。菜单中的勾号表示当前选择，也可在菜单里开启「登录时启动开关」。

发行包使用本地临时签名，未经过 Apple 公证。若系统拦截下载的应用，可检查源码并自行构建。切换时，旧线路上的专用连接会重新建立，播放可能短暂停顿。

## 数据与退出

- 应用在本机读取 Spotify 偏好设置，通过系统自带的 curl 和 Unix 套接字访问 mihomo。它读取连接列表，只关闭专用入口上仍走旧线路的连接。应用不会上传连接列表或偏好设置。
- 退出菜单栏开关会保留当前线路。退出 Clash 会关闭专用端口，可能导致 Spotify 无法联网。
- 如果要卸载，先把 Spotify 的代理选项改回原设置并重启 Spotify。在开关菜单中关闭登录启动，再退出开关。删除扩展脚本中两个 Spotify 标记之间的代码（含标记），重新应用配置，最后删除应用。

## 从源码构建

安装 Xcode 或 Command Line Tools 后，在项目根目录执行以下命令。

```sh
./Scripts/build.sh
open ".build/Spotify 线路开关.app"
```

运行测试还需要 Node.js 和已登录的 macOS 图形会话。测试使用模拟数据，不修改实际线路。

```sh
./Scripts/test.sh
```

这是独立开发的第三方工具，与 Spotify 和 Clash Verge Rev 无隶属关系。
