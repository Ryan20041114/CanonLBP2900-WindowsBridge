Canon LBP2900 — Windows 端 PDF 打印接收服务（修正版）
==========================================

用途：
  打印机 USB 插在运行本服务的这台 Windows 电脑上，Mac 直接把 PDF 发到这台电脑的
  9100 端口，本服务调用 Windows 上已安装的佳能 LBP2900 官方驱动打印。
  Mac 端不需要任何驱动或后台桥接程序。

本次修正：
  - 修复旧版 Windows PowerShell 2.0 下 "Get-CimInstance 无法识别" 导致安装失败的问题。
  - 文件统一放到 C:\ProgramData\LBP2900PrintBridge，避免提权后落到 Administrator 目录。
  - 开机自启快捷方式放到"所有用户"的启动目录，任何账户登录都会自动运行。

安装步骤（只需做一次，在插着打印机的这台 Windows 电脑上）：
  1. 把整个文件夹复制到这台 Windows 电脑上（例如桌面），覆盖旧文件。
  2. 双击运行 INSTALL.cmd，弹出管理员权限提示时点"是"。
  3. 看到 "=== DONE ===" 和 ":9100 LISTENING" 即安装成功。
  4. 回到 Mac 打印一份 PDF 即可，打印机有纸的话应该会出纸。

检查日志：
  C:\ProgramData\LBP2900PrintBridge\receiver.log
  每收到一份 PDF 都会记录大小和打印结果。
  也可以直接双击 CHECK.cmd，窗口会停住显示 9100 端口状态和日志最后 20 行。

开机自启：
  安装后会自动在所有用户的"启动"文件夹创建快捷方式，Windows 登录时自动在后台运行，
  没有黑窗口，不需要每次手动启动。

卸载：
  1. 删除 C:\ProgramData\Microsoft\Windows\Start Menu\Programs\Startup 里的
     "LBP2900 Print Receiver" 快捷方式。
  2. 在任务管理器结束 powershell.exe（命令行含 lbp2900_receiver.ps1）进程。
  3. 删除 C:\ProgramData\LBP2900PrintBridge 文件夹。
  4. 管理员命令行执行：
     netsh advfirewall firewall delete rule name="LBP2900 Print Receiver 9100"

常见问题：
  - 如果 INSTALL.cmd 没显示 9100 LISTENING：脚本会直接打印 receiver.log 内容，
    按日志排查；通常是端口被占用或 PowerShell 执行策略限制。
  - 如果日志显示收到 PDF 但没出纸：说明是 Windows 到打印机这一段的问题，
    请在这台 Windows 上打开"设备和打印机"，右键 Canon LBP2900 → 打印测试页，
    确认 Windows 本机打印正常、队列没有暂停/脱机、打印机开机且有纸。
  - 如果 A4 纸张尺寸不对：编辑 receiver.log 同目录下的 lbp2900_receiver.ps1，
    把 'paper=A4,fit' 改成 'fit'（跟随 PDF 页面尺寸）或去掉该参数。

程序说明：
  SumatraPDF-3.6.1-64.exe 来自 https://www.sumatrapdfreader.org （GPLv3 开源免费软件），
  仅用于把 PDF 提交给 Windows 打印驱动，不修改 PDF 内容。
