[English](README.md) · [Русский](README.ru.md) · [简体中文](README.zh-Hans.md) · [हिन्दी](README.hi.md) · [Español](README.es.md) · [العربية](README.ar.md) · [Français](README.fr.md)

# Spacer — 活跃工作期间保持 Mac 唤醒，分析磁盘、CPU 和内存

**[下载即可运行的 DMG](https://github.com/cnc-club/MacOS-Spacer/releases/download/v0.4.0/Spacer-0.4.0-macOS-arm64.dmg)** · Apple Silicon · macOS 14+

**核心功能：本地 Codex 会话正在工作时，Mac 保持唤醒；最后一个任务结束后，恢复正常睡眠条件。** 计划任务、空闲聊天以及已完成或中断的工作不计入。免费、开源，无广告、订阅或账户。

Spacer 将磁盘分析器 MacOS-Spacer、进程监视器 Pulse 和 RedEyes 的唤醒引擎整合为一个原生 SwiftUI 应用。提供英语、俄语、简体中文、印地语、西班牙语、阿拉伯语和法语界面，阿拉伯语采用从右到左的布局。

## 保持唤醒

打开“保持唤醒”，启用“活跃会话期间保持唤醒”。该功能在其他标签页打开时也继续工作，默认关闭。可选择登录时启动。

要合上 MacBook 的盖子，请先将 Spacer 复制到 Applications，然后设置可选的合盖服务并批准 macOS 管理员提示。显示“已就绪 — 可以合盖”后再合盖。没有服务时，只能防止空闲睡眠。关闭功能、关闭最后一个窗口或退出应用，会释放 Spacer 的睡眠请求；其他应用仍可能阻止睡眠。

请保持通风，不要将工作中的 Mac 放入包内。温度过高或未接电源且电量不超过 10% 时允许睡眠。服务在连接断开或短期租约到期后恢复自身更改。删除应用前请移除合盖服务。更新后可能需要重新设置服务。

![保持唤醒界面，示例数据](docs/screenshots/stay-awake-zh-Hans.png)

## 磁盘与进程

- 查看可用磁盘空间，分析主文件夹以外的可访问目录。
- 使用左侧文件夹树、可点击路径和双环图探索目录大小。
- 按名称或路径搜索，按大小排序，查看清理候选项目的原因。移到废纸篓前必须确认。
- 切换应用分组和单独进程，按 CPU 或 RSS 内存排序，搜索名称、PID 或路径。
- 阅读已知服务的用途和退出建议。只能在确认后请求普通应用正常退出，不能强制结束或自动结束系统服务。

CPU 数据来自 macOS `ps` 的采样或平均统计，100% 表示一个逻辑核心。RSS 不是“活动监视器”的内存占用或内存压力；共享内存可能重复计算，应用包外的辅助进程可能未包含。磁盘大小为逻辑大小，APFS、压缩和云端文件会影响实际释放空间。清理建议基于位置和修改时间，并不能证明文件无用。不检测重复文件，不保证加速。只允许将主文件夹内符合条件的文件移到废纸篓，不会清倒废纸篓。

## 下载与运行

打开提供的 **Spacer-0.4.0-macOS-arm64.dmg**，直接运行其中的 Spacer.app，或复制到 Applications。运行无需 Swift、Xcode 或终端。[GitHub 发布版](https://github.com/cnc-club/MacOS-Spacer/releases)。需要 **Apple Silicon（M1 或更新）和 macOS 14+**。应用采用本地签名，未经 Apple 公证，macOS 可能要求批准打开。

受保护文件夹可能需要“系统设置 → 隐私与安全性 → 完全磁盘访问权限”。进程监视无需管理员权限；可选的合盖服务安装需要管理员授权。

## 本地隐私与限制

仅读取本地 Codex 数据库中的状态元数据和工作锁，不读取会话标题或消息，不上传数据。数据库格式可能变化；状态不可用时会报告错误，并在六秒宽限期后释放睡眠请求。不会检测任意终端命令、远程任务或其他 AI 应用。

[构建与测试说明](README.md#build-from-source) · [本地化指南](docs/LOCALIZATION.md)。主项目采用 [MIT](LICENSE)，RedEyes 衍生组件保留 [0BSD](Sources/Spacer/Resources/Notices/RedEyes-0BSD.txt) 许可。Copyright © 2026 Nick。与 Apple 无关。
