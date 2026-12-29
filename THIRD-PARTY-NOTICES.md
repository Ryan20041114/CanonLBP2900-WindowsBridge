# 第三方组件声明 / Third-Party Notices

本仓库源代码采用 MITNC-1.0 许可，但下面列出的第三方组件除外（它们保持各自原有许可）。

## SumatraPDF 3.6.1 (64-bit portable)

- 文件：`SumatraPDF-3.6.1-64.exe`（约 20MB）
- 用途：接收器收到 PDF 后，用它把 PDF 提交给 Windows 上已安装的 Canon LBP2900 打印驱动（`-print-to ... -silent`）。不对 PDF 内容做修改。
- 许可：GNU General Public License v3.0 (GPLv3)
- 版权：Copyright (C) 2006-2026 Krzysztof Kowalczyk and contributors
- 上游源码：https://github.com/sumatrapdfreader/sumatrapdf
- 官方下载：https://www.sumatrapdfreader.org/
- 许可全文：https://www.gnu.org/licenses/gpl-3.0.html

**分发方式说明**：该程序**不在本 git 仓库中**（`.gitignore` 已排除）。它只被原样打进 GitHub Releases 的 `CanonLBP2900_WindowsBridge.zip` 附件，以及在用户按 `scripts/build_release_zip.py` 自行打包时放入。它不是本项目的衍生作品，本项目对其不主张任何版权，也不将其纳入 MITNC-1.0 的授权范围。需要源码请访问上面的上游仓库。

## MIT + NO CLAUDE License (MITNC-1.0)

- `LICENSE` 正文来自 https://github.com/the-shop/mitnc 的 `v1.0` 标签，按官方 README 的采用说明替换了版权行（The Shop → Ryxkaii）。
- 上游许可文本同样由其作者保留权利；本项目仅按说明采用该协议。
