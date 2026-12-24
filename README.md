# Popi — 公开内测发布与 LGPLv2.1 合规仓库

> 兼容 Emby 服务器（4.7 / 4.8 / 4.9）的现代桌面端影视播放器（Windows x64 公开内测先行）。  
> *Popi 为独立第三方客户端，与 Emby LLC 无关。*

## 下载 Windows x64 便携内测版

请前往本仓库右侧 **[Releases](https://github.com/xsuooo/popi-releases/releases)** 页面下载最新版本：

1. 下载 Popi-v*-windows-x64.zip 与同名 .sha256 校验文件。
2. 校验 SHA-256（PowerShell）：
   `powershell
   Get-FileHash .\Popi-v0.2.0-beta.1-windows-x64.zip -Algorithm SHA256
   `
3. 将压缩包**完整解压**到任意文件夹后运行 Popi.exe（请勿在压缩包内直接双击）。
4. **Windows SmartScreen 首次运行说明**：公开内测版暂未购置商业代码签名证书。若首次启动出现蓝色提示框「Windows 已保护你的电脑」，点击「更多信息」→「仍要运行」即可。

## 问题反馈与建议

欢迎在 **[Issues](https://github.com/xsuooo/popi-releases/issues)** 提交问题与功能建议。  
若反馈播放异常，请先在 Popi 的「设置 → 诊断与隐私合规」中点击 **「导出脱敏诊断报告」**（系统会自动抹除域名、IP、用户名、媒体文件名与凭据），将导出的 .txt 附在 Issue 中，能极大加快排查速度。

## LGPLv2.1 开源合规与可复现构建

Popi 严格动态链接纯 **LGPLv2.1+** 版本的 FFmpeg 与 libmpv（编译参数强制 --disable-gpl --disable-nonfree --disable-version3 与 -Dgpl=false，零 GPL 编码器与滤镜依赖）：

- 完整 GNU LGPLv2.1 协议全文：[COPYING.LESSER](./COPYING.LESSER)
- 开源合规声明与透明外联白名单：[LGPL_NOTICE.md](./LGPL_NOTICE.md)
- 可复现纯 LGPL libmpv-2.dll 编译与二进制审计脚本：[lgpl-build/](./lgpl-build/)
- 对应上游固定版本源码标签：
  - FFmpeg: 
7.1.1 (https://github.com/FFmpeg/FFmpeg/tree/n7.1.1)
  - mpv: 0.40.0 (https://github.com/mpv-player/mpv/tree/v0.40.0)