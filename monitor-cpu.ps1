PS P:\> .\monitor-cpu.ps1 -ProcessId 10972 -Seconds 10
16:58:06  PID 10972 (chrome)  now 0.00% of 1 core (0.00% of all 20)  avg 0.15%  max 1.54%  10/10s   Write-Host: P:\monitor-cpu.ps1:39
Line |
  39 |  … es.Count) samples, avg {0:N2}% of 1 core, max {1:N2}%." -f $avg, $max
     |                                                               ~~~~~~~~~~
     | 無法繫結參數 'ForegroundColor'。無法將值 "0.154096835733661" 轉換為 "System.ConsoleColor" 類型。錯誤: "無法將 識別碼名稱
     | 0.154096835733661 與有效的列舉程式名稱做比對。請指定下列其中一個列舉程式名稱，然後再試一次:  Black, DarkBlue, DarkGreen, DarkCyan, DarkRed,
     | DarkMagenta, DarkYellow, Gray, DarkGray, Blue, Green, Cyan, Red, Magenta, Yellow, White"
