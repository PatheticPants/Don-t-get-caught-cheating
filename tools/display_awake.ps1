# Wakes the display and keeps it on for -Minutes (Studio stops drawing frames, and screenshots hang, once the monitor sleeps).
param([int]$Minutes = 20)
Add-Type @'
using System; using System.Runtime.InteropServices;
public class DgccAwake {
  [DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint f);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, int dx, int dy, uint d, UIntPtr e);
}
'@
[DgccAwake]::mouse_event(1, 1, 0, 0, [UIntPtr]::Zero); [DgccAwake]::mouse_event(1, -1, 0, 0, [UIntPtr]::Zero)
[DgccAwake]::SetThreadExecutionState(0x80000003) | Out-Null   # ES_CONTINUOUS | ES_SYSTEM_REQUIRED | ES_DISPLAY_REQUIRED
Start-Sleep -Seconds ($Minutes * 60)
[DgccAwake]::SetThreadExecutionState(0x80000000) | Out-Null
