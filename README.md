# 休眠开关 · SleepToggle

一个用 Objective-C 和 AppKit 编写的 macOS 菜单栏工具。下载大文件、渲染视频或远程连接时，点一下菜单栏就能让 Mac 保持唤醒，同时允许屏幕按原设置熄灭。

## 从源码运行

在 Mac 上安装 Xcode Command Line Tools（如未安装，运行 `xcode-select --install`），然后在终端执行以下命令。

```sh
git clone https://github.com/skyflyme/SleepToggle.git
cd SleepToggle
make
open build/休眠开关.app
```

也可以把构建好的应用拖进「应用程序」。启动后直接进入「常醒」，图标位于屏幕顶部菜单栏。

## 操作

| 菜单栏状态 | 作用 |
| --- | --- |
| 常醒 | 通过 IOKit 阻止空闲睡眠。单击切换到「自动」。 |
| 自动 | 释放本应用的空闲睡眠请求。其他应用仍可能阻止睡眠。 |
| 合盖常醒 | 右键勾选「合盖不休眠（全局）」并授权。再次点击打开菜单，取消勾选后恢复之前的空闲模式。 |

右键或按住 Control 点击图标即可退出。普通常醒无需管理员权限。

## 合盖模式的限制

合盖模式调用 `pmset -a disablesleep 1`，影响整台 Mac，包括开盖时的自动和手动睡眠。这个选项未在本机 pmset 手册中列出，实际合盖效果可能随设备和系统版本变化。装包携带前请关闭此模式并确认电脑已睡眠。

如果本次运行开启了全局模式，正常退出时应用会请求授权恢复。强制退出或崩溃后，全局设置可能依然生效。先用 `pmset -g | grep SleepDisabled` 检查。若显示 1 且确定需要恢复系统睡眠，可运行以下命令。

```sh
sudo pmset -a disablesleep 0
```

## 测试

在已登录图形桌面的 Mac 上运行 `make test`。测试模拟全局设置的读取和写入，检查切换和退出恢复逻辑，不修改系统全局睡眠设置。实际合盖行为需在目标 Mac 上验证。

## 许可

[MIT](LICENSE)
