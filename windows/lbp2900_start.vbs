Set ws = CreateObject("WScript.Shell")
root = ws.ExpandEnvironmentStrings("%ProgramData%") & "\LBP2900PrintBridge"
ws.Run "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & root & "\lbp2900_receiver.ps1""", 0, False
