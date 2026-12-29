# Canon LBP2900 Windows 打印桥接

[![License: MITNC-1.0](https://img.shields.io/badge/License-MITNC--1.0-red.svg)](https://github.com/the-shop/mitnc)

让 **没有 macOS 驱动的老款 Canon LBP2900** 也能从 Mac 正常打印：
Mac 直接把 PDF 发给一台插着 USB 打印机的 Windows 电脑，由 Windows 上已装好的佳能官方驱动完成渲染和出纸。

> 适用场景：打印机 USB 接在 Windows 上，Mac（含 Apple Silicon / macOS 27）通过局域网打印时，CUPS 里反复显示"已暂停 / 打印机没有响应"，点"继续"后马上又变成已暂停。

## 为什么需要它

- 佳能没有为**原版 LBP2900** 提供 Mac 驱动。LBP2900 是 CAPT 主机渲染打印机，且需要与驱动做 USB 双向状态握手。
- 市面上给 LBP2900+ / LBP3000 用的 Mac 驱动生成的是 LBP3000 方言的 CAPT 流，原版 LBP2900 不认——Windows 显示"已受理"，但打印机永远不出纸。
- Windows 的 LPD 打印共享是单向通道，CAPT 驱动跑不通；macOS 27 又禁用了 raw 队列。
- 最稳的做法：**让 Windows 自己的佳能驱动去打印**。Mac 只负责把 PDF 送过去。

## 工作原理

```
Mac (macOS / CUPS)                              Windows (打印机所在的电脑)
┌────────────────────────────┐   TCP 9100      ┌─────────────────────────────────────────┐
│ 应用 → 打印对话框           │   原始 PDF      │ lbp2900_receiver.ps1 (TcpListener)      │
│ 队列 Canon_LBP2900         │ ──────────────► │   → 保存临时 PDF                         │
│ 直通 PPD，不做任何转换      │                 │   → SumatraPDF -print-to "Canon LBP2900" │
└────────────────────────────┘                 │   → Windows 佳能官方驱动 → USB → 出纸     │
                                               │ receiver.log 记录每一步                   │
                                               └─────────────────────────────────────────┘
```

- Mac 端不需要任何驱动、不需要后台程序。队列使用一个"直通 PPD"，CUPS 的 socket 后端把 PDF 原样发出。
- Windows 端是一个约 100 行的 PowerShell 接收器：收到 PDF 后调用 SumatraPDF 绿色版，提交给 Windows 已安装的 Canon LBP2900 驱动。
- Windows 端兼容 Windows 7 / PowerShell 2.0（结束旧进程时自动在 `Get-CimInstance` 与 `Get-WmiObject` 之间回退）。
- 安装目录统一为 `C:\ProgramData\LBP2900PrintBridge`，开机自启快捷方式放在"所有用户"的启动目录，登录后自动在后台运行、没有黑窗口。

## 仓库结构

```
├── windows/                           # 拷到 Windows 上使用
│   ├── INSTALL.cmd                    # 一键安装（自动请求管理员权限）
│   ├── CHECK.cmd                      # 查看 9100 端口状态 + 最近 20 行日志
│   ├── lbp2900_receiver.ps1           # 9100 端口 PDF 接收器
│   ├── lbp2900_start.vbs              # 无窗口后台启动
│   └── README.txt                     # Windows 端离线说明（UTF-8 BOM）
├── mac/
│   ├── Canon_LBP2900_Passthrough.ppd  # 直通 PPD（PDF 不做转换）
│   └── setup-mac-queue.sh             # 创建/更新队列并设为默认
├── scripts/build_release_zip.py       # 打 Release 用的完整 zip（含 SumatraPDF）
├── THIRD-PARTY-NOTICES.md             # 第三方组件声明
└── LICENSE                            # MITNC-1.0（MIT + NO CLAUDE License）
```

## 前置条件

- 一台 Windows 电脑（Windows 7 及以上），USB 接着 Canon LBP2900，**已安装佳能官方驱动且本机能正常打印测试页**；打印机在"设备和打印机"里的名称是 `Canon LBP2900`（不一致时改 `lbp2900_receiver.ps1` 里的 `$PrinterName`）。
- 一台 Mac（任意现代 macOS，Intel / Apple Silicon 均可），与 Windows 在同一局域网。
- Windows 的 IP 保持固定（在路由器里给 Windows 保留 DHCP 地址）。下文用 `192.168.1.100` 仅作**占位示例**，请一律换成你自己的 Windows 实际 IP。

## 快速开始

### 1. Windows 端（只做一次）

**方式 A（推荐）**：到 [Releases](https://github.com/Ryan20041114/CanonLBP2900-WindowsBridge/releases/latest) 下载 `CanonLBP2900_WindowsBridge.zip`（已内置 SumatraPDF 3.6.1 绿色版和 `CHECK.cmd`），解压到任意目录，双击 `INSTALL.cmd`，弹出 UAC 时点"是"。

> 说明：Release zip 内含第三方组件 **SumatraPDF 3.6.1（GPLv3 许可）**，由上游原样附带、不在本 git 仓库中，详见 [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md)。

**方式 B（从源码）**：把 `windows/` 下 4 个脚本复制到一个文件夹，再从 [sumatrapdfreader.org](https://www.sumatrapdfreader.org/) 下载 `SumatraPDF-3.6.1-64.exe`（或解压官方 zip 得到）放到同一文件夹，双击 `INSTALL.cmd`。

看到下面的输出即成功：

```
[5/5] Checking port 9100...
  TCP    0.0.0.0:9100           0.0.0.0:0              LISTENING       xxxx

=== DONE ===
Receiver is running and will auto-start on Windows login.
Log file: C:\ProgramData\LBP2900PrintBridge\receiver.log
```

安装脚本会：把文件复制到 `C:\ProgramData\LBP2900PrintBridge` → 防火墙放行 TCP 9100 → 给 Users 组读写权限 → 结束旧接收器进程 → 通过 `lbp2900_start.vbs` 后台启动接收器 → 检查端口监听。接收器首次运行会在所有用户的启动目录创建 `LBP2900 Print Receiver` 快捷方式，之后每次登录自动在后台运行。

### 2. Mac 端（只做一次）

```bash
chmod +x mac/setup-mac-queue.sh
./mac/setup-mac-queue.sh 192.168.1.100     # 占位示例，换成你的 Windows 实际 IP
```

脚本会创建（或更新）名为 `Canon_LBP2900` 的队列并设为默认。等价的手动命令：

```bash
lpadmin -p Canon_LBP2900 -E -v "socket://192.168.1.100:9100" \
  -P "$PWD/mac/Canon_LBP2900_Passthrough.ppd" -D "Canon LBP2900" -L "Windows print bridge"
lpadmin -d Canon_LBP2900
```

### 3. 打印验证

Mac 上按 ⌘P 打印任意 PDF，或在终端 `lp -d Canon_LBP2900 -t "test" some.pdf`。
Windows 上双击 `CHECK.cmd` 可以看到端口状态和 `receiver.log` 最后 20 行，正常应依次出现：

```
Receiver started, port=9100, printer=Canon LBP2900
Received PDF: 123456 bytes -> printing to "Canon LBP2900"
SumatraPDF exit code=0
```

## 故障排查

| 现象 | 可能原因 / 处理 |
|---|---|
| `CHECK.cmd` 显示 `NOT LISTENING` | 接收器没跑起来。重新双击 `INSTALL.cmd`；再看 `C:\ProgramData\LBP2900PrintBridge\receiver.log` 末尾的错误（常见：9100 被占用、PowerShell 执行策略）。 |
| 日志没有新的 `Received PDF` | Mac 没连到 Windows：确认 IP 没变、Windows 开着机、防火墙规则 `LBP2900 Print Receiver 9100` 存在。Mac 上 `nc -z -G 3 <IP> 9100` 应可达。 |
| 日志有 `Received PDF` 但不出纸，`SumatraPDF exit code=0` | 问题在 Windows 本机到打印机：在 Windows"设备和打印机"里右键 `Canon LBP2900` → 打印测试页；检查队列是否暂停/脱机、打印机是否开机有纸、USB 线是否正常。 |
| 日志出现 `Ignored non-PDF job` | 发来的不是 PDF。macOS 应用打印默认输出 PDF；命令行直接 `lp` 打印 txt 等文件不行，先在应用里打印/导出为 PDF。 |
| Mac 又显示"已暂停 / 打印机未响应" | 通常是因为 Windows 端没有在监听（接收器没启动或中途退出），任务失败后队列被 CUPS 自动停用。先在 Windows 上双击 `CHECK.cmd` 确认 9100 是否 `LISTENING`；接收器没跑就重新运行 `INSTALL.cmd`（或手动运行 `lbp2900_start.vbs`），再在 Mac 上执行 `cupsenable Canon_LBP2900` 重新启用队列。 |
| 纸张大小不对 | 编辑 `C:\ProgramData\LBP2900PrintBridge\lbp2900_receiver.ps1`，把 `-print-settings 'paper=A4,fit'` 改为 `'fit'`（跟随 PDF 页面尺寸），保存后重新运行 `INSTALL.cmd`。 |
| `SumatraPDF exit code` 非 0 | 打印机名称对不上。在 Windows 打开"设备和打印机"核对名称是否严格等于 `Canon LBP2900`，否则改 `$PrinterName`。 |
| 换了 Windows IP | Mac 上重新执行 `./mac/setup-mac-queue.sh <新IP>`（或 `lpadmin -p Canon_LBP2900 -v "socket://<新IP>:9100"`）。 |

日志位置：`C:\ProgramData\LBP2900PrintBridge\receiver.log`。

## 卸载

**Windows**（管理员命令行）：

```bat
:: 1) 删除"所有用户"启动目录里的快捷方式（旧版的当前用户启动目录里也检查一下）
del "C:\ProgramData\Microsoft\Windows\Start Menu\Programs\Startup\LBP2900 Print Receiver.lnk"
:: 2) 结束接收器进程（任务管理器里找命令行含 lbp2900_receiver.ps1 的 powershell.exe，或重启）
:: 3) 删除安装目录
rmdir /s /q "C:\ProgramData\LBP2900PrintBridge"
:: 4) 删除防火墙规则
netsh advfirewall firewall delete rule name="LBP2900 Print Receiver 9100"
```

**macOS**：

```bash
lpadmin -x Canon_LBP2900
```

## 安全说明

- 接收器监听 `0.0.0.0:9100`，**没有任何认证**：同一局域网内任何设备都可以向它发送 PDF 并让它打印。仅建议在家庭 / 可信内网使用，不要把 9100 端口映射到公网或暴露到不可信网络。
- 如果只想允许 Mac 的 IP 访问，把防火墙规则收紧：先 `netsh advfirewall firewall delete rule name="LBP2900 Print Receiver 9100"`，再 `netsh advfirewall firewall add rule name="LBP2900 Print Receiver 9100" dir=in action=allow protocol=TCP localport=9100 remoteip=<Mac的IP>`。
- 接收器只接受头部 1024 字节内含 `%PDF` 的连接，其余直接丢弃并记日志；临时 PDF 打印后即删除。

## 与原版安装包的差异

本仓库以 2026-12-29 实测成功的那套方案为基准，做了一处修正和两处补充：

1. **修正 `INSTALL.cmd` 第 4 步**：原版同步调用 PowerShell 启动接收器，而接收器是常驻进程，导致安装脚本卡在第 4 步、走不到第 5 步的端口检查和 `=== DONE ===`。现改为调用现成的 `lbp2900_start.vbs` 后台启动，安装流程可以完整走完。
2. **补回 `CHECK.cmd`**：它在原会话后段被加入，但你手上那份 zip 里没有，这里补齐并在 `windows/README.txt` 中同步说明。
3. **补充 `mac/`**：原会话中 Mac 端是手工执行的命令（直通 PPD + `lpadmin`），这里固化成 PPD 文件和配置脚本，方便他人复用。

接收器 `lbp2900_receiver.ps1`、`lbp2900_start.vbs` 的文本与原版一致。

## 已知限制

- 仅处理 PDF；一次只串行处理一个任务。
- 默认按 A4 缩放打印（`paper=A4,fit`）。
- 单文件上限 200MB，单个连接读取时长上限 180 秒。
- 依赖 Windows 上已安装的佳能 LBP2900 官方驱动；换其他打印机型号需改 `$PrinterName`（其他 CAPT 机型理论可用，未测试）。
- Windows 端接收器是**单进程常驻**程序：如果它意外退出（崩溃、被杀进程、注销/重启后自启失败），Windows 不再监听 9100，Mac 端会再次表现为"已暂停 / 打印机未响应"。恢复操作：在 Windows 上重新运行 `INSTALL.cmd`，或手动运行 `lbp2900_start.vbs`（之后用 `CHECK.cmd` 确认 `LISTENING`），再在 Mac 上执行 `cupsenable Canon_LBP2900`。

## English

A tiny print bridge for the **Canon LBP2900** — an old CAPT host-based printer with no macOS driver. A Windows PC with the printer on USB and Canon's official driver runs a PowerShell receiver on TCP 9100. macOS prints through a passthrough CUPS queue (`socket://<windows-ip>:9100`) that sends raw PDF bytes; the receiver hands each PDF to SumatraPDF, which prints via the installed Windows driver. No Mac driver, no Mac daemon, no SMB/LPD print sharing needed.

Quick start: run `INSTALL.cmd` on Windows (with `SumatraPDF-3.6.1-64.exe` beside the scripts, or use the release zip), then on macOS run `./mac/setup-mac-queue.sh <windows-ip>` and print a PDF. Tested with Windows PowerShell 2.0 and macOS 27 on Apple Silicon. Port 9100 is unauthenticated — trusted LANs only.

## 协议

- 本项目代码采用 **[MITNC-1.0（MIT + NO CLAUDE License）](LICENSE)**：对除 Anthropic, PBC 及其关联方之外的所有人，按 MIT 条款授予使用、修改、分发、商用的权利；对 Anthropic 及其关联方、代表其行事的员工/承包商、其爬虫与模型训练/评测流水线不授予任何权利。衍生作品须保留同一排除条款。
- 这是 **source-available** 许可，不是 OSI 定义的开源许可（OSI 不允许针对特定主体的歧视条款）。
- `SumatraPDF-3.6.1-64.exe` 是第三方软件（GPLv3），不纳入本仓库，仅在 Release 的 zip 中原样附带，详见 [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md)。
