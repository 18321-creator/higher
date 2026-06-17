<#
    .NOTES
    [HIGHER PREMIUM SYSTEM - FIREBASE HWID FIX]
    ต้องรัน PowerShell ในฐานะ Administrator เท่านั้น
#>

# บังคับสีพื้นหลังหน้าต่างคอนโซลให้เป็นสีดำสนิททันที (ไม่ต้องขยับหน้าต่าง)
$host.UI.RawUI.BackgroundColor = "Black"
$host.UI.RawUI.ForegroundColor = "White"
Clear-Host

# บังคับการส่งข้อมูลผ่าน TLS 1.2 เพื่อป้องกัน Network Error กับ Firebase
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
[Console]::OutputEncoding = [System.Text.Encoding]::ASCII

# ==============================================================================
# SECTION 0: CONSOLE WINDOW OPTIMIZATION
# ==============================================================================
$host.UI.RawUI.WindowTitle = "HIGHER PREMIUM SYSTEM v2.4"
$WindowSize = New-Object System.Management.Automation.Host.Size(68, 24)
$host.UI.RawUI.BufferSize = $WindowSize
$host.UI.RawUI.WindowSize = $WindowSize
Clear-Host

# ==============================================================================
# SECTION 1: STACKX FIREBASE CONFIGURATION & HWID FUNCTIONS
# ==============================================================================
$DbUrl = "https://keyshigher-default-rtdb.asia-southeast1.firebasedatabase.app/licenses"

# กำหนดค่าหัวการส่งข้อมูลสำหรับบีบอัดความปลอดภัย ป้องกันการโดนบล็อกจากไฟร์วอลล์
$Headers = @{
    "User-Agent" = "Mozilla/5.0 (Windows NT 10.0; Win64; x64)"
}

function Get-HWID {
    return (Get-CimInstance Win32_ComputerSystemProduct).UUID
}

function Show-Typewriter {
    param ([string]$text, [int]$delay = 10, [string]$color = "Cyan")
    [Console]::ForegroundColor = $color
    foreach ($char in $text.ToCharArray()) {
        Write-Host $char -NoNewline
        Start-Sleep -milliSeconds $delay
    }
    Write-Host ""
}

function Show-Loading-Effect {
    param ([string]$statusText)
    $frames = @("⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏")
    for ($i = 0; $i -lt 4; $i++) {
        foreach ($frame in $frames) {
            Write-Host "`r          $frame $statusText..." -ForegroundColor Yellow -NoNewline
            Start-Sleep -milliSeconds 20
        }
    }
    Write-Host "`r          [+] $statusText DONE!     " -ForegroundColor Green
    Start-Sleep -milliSeconds 200
}

function Read-Secure-Key {
    $key = ""
    while ($true) {
        $charInfo = [Console]::ReadKey($true)
        if ($charInfo.Key -eq "Enter") {
            Write-Host ""
            break
        }
        elseif ($charInfo.Key -eq "Backspace") {
            if ($key.Length -gt 0) {
                $key = $key.SubString(0, $key.Length - 1)
                Write-Host "`b `b" -NoNewline
            }
        }
        else {
            $key += $charInfo.KeyChar
            Write-Host "★" -NoNewline -ForegroundColor "Cyan"
        }
    }
    return $key
}

# เริ่มต้นแสดงผลหน้าต่างต้อนรับ
[Console]::ForegroundColor = "Cyan"
"┌" + ("─" * 60) + "┐" | foreach { Show-Typewriter $_ 2 "Cyan" }
Show-Typewriter " │                WELCOME TO HIGHER PREMIUM SYSTEM             │" 5 "White"
Show-Typewriter " │                [ DEVELOPED BY SYSTEM OVERLORD ]             │" 5 "DarkCyan"
"└" + ("─" * 60) + "┘" | foreach { Show-Typewriter $_ 2 "Cyan" }
Write-Host ""

Show-Typewriter " [+] SECURITY CHECK REQUIRED." 10 "Yellow"
Show-Typewriter " [!] Please enter your STACKX License Key to access..." 10 "White"
Write-Host ""

[Console]::ForegroundColor = "Gray"
Write-Host " ┌──────────────────────────────────────────────────────────┐"
Write-Host "  ENTER KEY: " -NoNewline -ForegroundColor "White"

$UserKey = Read-Secure-Key
Write-Host " └──────────────────────────────────────────────────────────┘" -ForegroundColor "Gray"
Write-Host ""

if ([string]::IsNullOrWhiteSpace($UserKey)) {
    Write-Host " [-] Authentication Aborted: License key cannot be empty." -ForegroundColor Red
    Start-Sleep 3 ; exit
}

$UserKey = $UserKey.Trim()

Show-Loading-Effect "CONNECTING TO STACKX AUTH SERVERS"
Show-Loading-Effect "VERIFYING CRYPTO LICENSE DATA"

# --- [ บล็อกประมวลผลสิทธิ์จาก FIREBASE ] ---
try {
    $CleanUrl = "$DbUrl/$UserKey.json?nocache=" + (Get-Random)
    $data = Invoke-RestMethod -Uri $CleanUrl -Method Get -Headers $Headers

    if ($null -eq $data -or $data -eq "null") {
        Clear-Host
        Write-Host "`n`n"
        Write-Host " [X] Authentication Failed: License key does not exist." -ForegroundColor Red
        Start-Sleep 3 ; exit
    }

    if ($data.status -ne "active") {
        Clear-Host
        Write-Host "`n`n"
        Write-Host " [X] Authentication Failed: License is expired or revoked." -ForegroundColor Red
        Start-Sleep 3 ; exit
    }

    $myHwid = Get-HWID

    if ($null -eq $data.hwid -or [string]::IsNullOrWhiteSpace($data.hwid)) {
        Write-Host " [*] Binding hardware signature to STACKX Network..." -ForegroundColor Yellow
        
        $payload = @{ hwid = $myHwid } | ConvertTo-Json
        $patchUrl = "$DbUrl/$UserKey.json"
        
        $null = Invoke-RestMethod -Uri $patchUrl -Method Patch -Body $payload -ContentType "application/json" -Headers $Headers
        
        Write-Host " [+] Hardware bound successfully." -ForegroundColor Green
        Start-Sleep -Milliseconds 600
    } 
    elseif ($data.hwid -ne $myHwid) {
        Clear-Host
        Write-Host "`n`n"
        Write-Host " [X] Security Alert: Hardware ID mismatch detected." -ForegroundColor Red
        Write-Host " [!] This license is strictly locked to another machine." -ForegroundColor Yellow
        Start-Sleep 3 ; exit
    }

    Clear-Host
    Write-Host "`n`n"
    [Console]::ForegroundColor = "Green"
    Write-Host " 🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩"
    Write-Host " 🟩                                                        🟩"
    Write-Host " 🟩      >>> ACCESS GRANTED! STACKX VERIFIED <<<            🟩"
    Write-Host " 🟩                                                        🟩"
    Write-Host " 🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩🟩"
    Write-Host ""
    Show-Typewriter " [+] Loading UI Components..." 10 "Green"
    Show-Typewriter " [+] Initializing C# Memory Engine v2.4..." 10 "Green"
    Start-Sleep -Seconds 1

} catch {
    Clear-Host
    Write-Host " [X] Network Error: Could not reach STACKX Authentication Servers." -ForegroundColor Red
    Write-Host " [!] Error Detail: $_" -ForegroundColor DarkGray
    Start-Sleep 5 ; exit
}


# ==============================================================================
# SECTION 2: C# MEMORY SCANNER ENGINE (WIN32 APIS)
# ==============================================================================
$CSharpCode = @"
using System;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Collections.Generic;

public class MemoryScanner 
{
    [DllImport("kernel32.dll")]
    public static extern IntPtr OpenProcess(int dwDesiredAccess, bool bInheritHandle, int dwProcessId);

    [DllImport("kernel32.dll")]
    public static extern bool ReadProcessMemory(IntPtr hProcess, IntPtr lpBaseAddress, byte[] lpBuffer, int dwSize, out int lpNumberOfBytesRead);

    [DllImport("kernel32.dll")]
    public static extern bool WriteProcessMemory(IntPtr hProcess, IntPtr lpBaseAddress, byte[] lpBuffer, int dwSize, out int lpNumberOfBytesWritten);

    [DllImport("kernel32.dll")]
    public static extern int VirtualQueryEx(IntPtr hProcess, IntPtr lpAddress, out MEMORY_BASIC_INFORMATION lpBuffer, int dwLength);

    [DllImport("kernel32.dll")]
    public static extern bool VirtualProtectEx(IntPtr hProcess, IntPtr lpAddress, IntPtr dwSize, uint flNewProtect, out uint lpflOldProtect);

    [StructLayout(LayoutKind.Sequential)]
    public struct MEMORY_BASIC_INFORMATION 
    {
        public IntPtr BaseAddress;
        public IntPtr AllocationBase;
        public uint AllocationProtect;
        public IntPtr RegionSize;
        public uint State;
        public uint Protect;
        public uint Type;
    }

    const int PROCESS_ALL_ACCESS = 0x1F0FFF;
    const uint MEM_COMMIT = 0x1000;
    const uint PAGE_EXECUTE_READWRITE = 0x40;

    public static IntPtr TargetProcessHandle = IntPtr.Zero;
    public static int TargetProcessId = 0;
    
    public struct ReplacedMemory
    {
        public IntPtr Address;
        public byte[] OriginalBytes;
    }
    
    public static List<ReplacedMemory> HistoryList = new List<ReplacedMemory>();
    
    public static bool IsGhostXActive = false;
    public static string CrChStatus = "ORIGINAL";

    public static bool AttachToProcess(string processName) 
    {
        Process[] processes = Process.GetProcesses();
        foreach (Process p in processes) 
        {
            if (p.ProcessName.IndexOf(processName, StringComparison.OrdinalIgnoreCase) >= 0) 
            {
                TargetProcessId = p.Id;
                TargetProcessHandle = OpenProcess(PROCESS_ALL_ACCESS, false, p.Id);
                return TargetProcessHandle != IntPtr.Zero;
            }
        }
        return false;
    }

    public static int PatchAOB(byte[] find, byte[] replace, string mode) 
    {
        if (TargetProcessHandle == IntPtr.Zero) return -1;

        int patchCount = 0;
        long address = 0;
        MEMORY_BASIC_INFORMATION mbi;

        while (VirtualQueryEx(TargetProcessHandle, (IntPtr)address, out mbi, Marshal.SizeOf(typeof(MEMORY_BASIC_INFORMATION))) > 0) 
        {
            if (mbi.State == MEM_COMMIT) 
            {
                long regionSize = (long)mbi.RegionSize;
                byte[] buffer = new byte[regionSize];
                int bytesRead;

                if (ReadProcessMemory(TargetProcessHandle, mbi.BaseAddress, buffer, (int)regionSize, out bytesRead)) 
                {
                    for (int i = 0; i <= bytesRead - find.Length; i++) 
                    {
                        bool match = true;
                        for (int j = 0; j < find.Length; j++) 
                        {
                            if (buffer[i + j] != find[j]) { match = false; break; }
                        }

                        if (match) 
                        {
                            IntPtr patchAddress = (IntPtr)((long)mbi.BaseAddress + i);
                            uint oldProtect;
                            
                            VirtualProtectEx(TargetProcessHandle, patchAddress, (IntPtr)replace.Length, PAGE_EXECUTE_READWRITE, out oldProtect);
                            
                            int bytesWritten;
                            if (WriteProcessMemory(TargetProcessHandle, patchAddress, replace, replace.Length, out bytesWritten)) 
                            {
                                patchCount++;
                                if (mode == "Cr" || mode == "CH")
                                {
                                    ReplacedMemory mem = new ReplacedMemory();
                                    mem.Address = patchAddress;
                                    mem.OriginalBytes = find;
                                    HistoryList.Add(mem);
                                }
                                i += find.Length - 1;
                            }
                            VirtualProtectEx(TargetProcessHandle, patchAddress, (IntPtr)replace.Length, oldProtect, out oldProtect);
                        }
                    }
                }
            }
            address = (long)mbi.BaseAddress + (long)mbi.RegionSize;
        }

        if (patchCount > 0)
        {
            if (mode == "GHOSTX") IsGhostXActive = true;
            if (mode == "Cr") CrChStatus = "HIGH CR";
            if (mode == "CH") CrChStatus = "LOW CR";
        }
        return patchCount;
    }

    public static int ResetCrCh() 
    {
        if (TargetProcessHandle == IntPtr.Zero || HistoryList.Count == 0) return 0;
        int resetCount = 0;
        
        foreach (ReplacedMemory mem in HistoryList) 
        {
            uint oldProtect;
            VirtualProtectEx(TargetProcessHandle, mem.Address, (IntPtr)mem.OriginalBytes.Length, PAGE_EXECUTE_READWRITE, out oldProtect);
            
            int bytesWritten;
            if (WriteProcessMemory(TargetProcessHandle, mem.Address, mem.OriginalBytes, mem.OriginalBytes.Length, out bytesWritten)) {
                resetCount++;
            }
            VirtualProtectEx(TargetProcessHandle, mem.Address, (IntPtr)mem.OriginalBytes.Length, oldProtect, out oldProtect);
        }
        HistoryList.Clear();
        CrChStatus = "ORIGINAL";
        return resetCount;
    }
}
"@

Add-Type -TypeDefinition $CSharpCode

# ==============================================================================
# SECTION 3: INTERACTIVE CYBER MENU SYSTEM
# ==============================================================================
function Draw-Header {
    Clear-Host
    [Console]::BackgroundColor = "Black"
    [Console]::ForegroundColor = "Cyan"
    
    Write-Host " ┌─────────────────────────────────────────────────────────┐"
    Write-Host " │  ██╗  ██╗██╗ ██████╗ ██╗  ██╗███████╗██████╗            │"
    Write-Host " │  ██║  ██║██║██╔════╝ ██║  ██║██╔════╝██╔══██╗           │"
    Write-Host " │  ███████║██║██║  ███╗███████║█████╗  ██████╔╝           │"
    Write-Host " │  ██╔══██║██║██║   ██║██╔══██║██╔══╝  ██╔══██╗           │"
    Write-Host " │  ██║  ██║██║╚██████╔╝██║  ██║███████╗██║  ██║           │"
    Write-Host " │  ╚═╝  ╚═╝╚═╝ ╚═════╝ ╚═╝  ╚═╝╚══════╝╚═╝  ╚═╝           │"
    Write-Host " └─────────────────────────────────────────────────────────┘"
    
    Write-Host "  ── SYSTEM MONITOR ───────────────────────────────────────" -ForegroundColor Gray
    if ([MemoryScanner]::TargetProcessId -ne 0) {
        Write-Host "   [+] TARGET PROCESS :" -NoNewline -ForegroundColor White
        Write-Host " ONLINE " -BackgroundColor Green -ForegroundColor Black -NoNewline
        Write-Host " (PID: $([MemoryScanner]::TargetProcessId))" -ForegroundColor Green
    } else {
        Write-Host "   [-] TARGET PROCESS :" -NoNewline -ForegroundColor White
        Write-Host " OFFLINE " -BackgroundColor Red -ForegroundColor White -NoNewline
        Write-Host " (Select 'Scan & Attach')" -ForegroundColor DarkGray
    }
    
    Write-Host "   [•] GHOSTX STATUS  : " -NoNewline -ForegroundColor White
    if ([MemoryScanner]::IsGhostXActive) { Write-Host "PATCHED" -ForegroundColor Green } else { Write-Host "READY" -ForegroundColor DarkGray }
    
    Write-Host "   [•] CR/CH MODE     : " -NoNewline -ForegroundColor White
    if ([MemoryScanner]::CrChStatus -eq "HIGH CR") { Write-Host "HIGH CR MODE" -ForegroundColor Yellow }
    elseif ([MemoryScanner]::CrChStatus -eq "LOW CR") { Write-Host "LOW CR MODE" -ForegroundColor Magenta }
    else { Write-Host "ORIGINAL/RESET" -ForegroundColor Gray }
    
    Write-Host "  ─────────────────────────────────────────────────────────" -ForegroundColor Gray
}

function Show-Menu {
    param (
        [int]$selectedIndex,
        [array]$options
    )
    Draw-Header
    Write-Host "   Use [▲/▼] Arrows to navigate | [Enter] to execute`n" -ForegroundColor DarkGray

    for ($i = 0; $i -lt $options.Length; $i++) {
        if ($i -eq $selectedIndex) {
            Write-Host "     ►  $($options[$i])  " -ForegroundColor Black -BackgroundColor Cyan
        } else {
            Write-Host "        $($options[$i])" -ForegroundColor White -BackgroundColor Black
        }
    }
    Write-Host ""
    [Console]::BackgroundColor = "Black"
    [Console]::ForegroundColor = "White"
}

$GhostX_Find    = [byte[]](0x0F, 0x28, 0x9D, 0x10, 0x0F, 0x22, 0x9D, 0x00, 0x00, 0xF2)
$GhostX_Replace = [byte[]](0x0F, 0x28, 0x6D, 0x10, 0x0F, 0x22, 0x9D, 0x00, 0x00, 0xF2)

$Cr_Find        = [byte[]](0x00, 0x00, 0x00, 0x00, 0xCD, 0xCC, 0x9C, 0x40, 0x00, 0x00, 0x20, 0x41, 0x00, 0x00, 0x48, 0x41, 0x00, 0x00, 0x00, 0x00)
$Cr_Replace     = [byte[]](0x39, 0xB4, 0x48, 0xBD, 0x29, 0x5C, 0xA7, 0x40, 0x00, 0x00, 0x20, 0x41, 0x00, 0x00, 0x48, 0x41, 0x00, 0x00, 0x80, 0x3E)

$Ch_Find        = [byte[]](0x00, 0x00, 0x00, 0x00, 0xCD, 0xCC, 0x9C, 0x40, 0x00, 0x00, 0x20, 0x41, 0x00, 0x00, 0x48, 0x41, 0x00, 0x00)
$Ch_Replace     = [byte[]](0x92, 0xC2, 0xF5, 0xBC, 0x29, 0x5C, 0xA7, 0x40, 0x00, 0x00, 0x20, 0x41, 0x00, 0x00, 0x48, 0x41, 0x00, 0x00)

$menuOptions = @(
    "Scan & Attach to GTAProcess",
    "Patch GHOSTX",
    "Enable HIGH CR Mode (Cr)",
    "Enable LOW CR Mode (CH)",
    "RESET CR / CH VALUE (Return to Normal)",
    "Exit Program"
)
$currentIndex = 0
$running = $true

while ($running) {
    Show-Menu -selectedIndex $currentIndex -options $menuOptions
    $keyInfo = [Console]::ReadKey($true)
    
    switch ($keyInfo.Key) {
        "UpArrow" {
            $currentIndex--
            if ($currentIndex -lt 0) { $currentIndex = $menuOptions.Length - 1 }
        }
        "DownArrow" {
            $currentIndex++
            if ($currentIndex -ge $menuOptions.Length) { $currentIndex = 0 }
        }
        "Enter" {
            Draw-Header
            Write-Host "`n  [!] Executing: $($menuOptions[$currentIndex])...`n" -ForegroundColor Cyan
            
            switch ($currentIndex) {
                0 { 
                    Write-Host "  [*] Searching for 'GTAProcess'..." -ForegroundColor Yellow
                    if ([MemoryScanner]::AttachToProcess("GTAProcess")) {
                        Write-Host "  [+] Connection established successfully!" -ForegroundColor Green
                    } else {
                        Write-Host "  [X] Target process not found!" -ForegroundColor Red
                    }
                }
                1 { 
                    if ([MemoryScanner]::TargetProcessHandle -eq [IntPtr]::Zero) {
                        Write-Host "  [X] Error: Please attach first!" -ForegroundColor Red
                    } else {
                        Write-Host "  [*] Scanning & Injecting GHOSTX..." -ForegroundColor Yellow
                        $count = [MemoryScanner]::PatchAOB($GhostX_Find, $GhostX_Replace, "GHOSTX")
                        Write-Host "  [+] Success: Modified $count memory zones." -ForegroundColor Green
                    }
                }
                2 { 
                    if ([MemoryScanner]::TargetProcessHandle -eq [IntPtr]::Zero) {
                        Write-Host "  [X] Error: Please attach first!" -ForegroundColor Red
                    } elseif ([MemoryScanner]::CrChStatus -ne "ORIGINAL") {
                        Write-Host "  [X] Error: RESET before switching modes!" -ForegroundColor Red
                    } else {
                        Write-Host "  [*] Injecting HIGH CR Mode..." -ForegroundColor Yellow
                        $count = [MemoryScanner]::PatchAOB($Cr_Find, $Cr_Replace, "Cr")
                        Write-Host "  [+] Success: Modified $count locations." -ForegroundColor Green
                    }
                }
                3 { 
                    if ([MemoryScanner]::TargetProcessHandle -eq [IntPtr]::Zero) {
                        Write-Host "  [X] Error: Please attach first!" -ForegroundColor Red
                    } elseif ([MemoryScanner]::CrChStatus -ne "ORIGINAL") {
                        Write-Host "  [X] Error: RESET before switching modes!" -ForegroundColor Red
                    } else {
                        Write-Host "  [*] Injecting LOW CR Mode..." -ForegroundColor Yellow
                        $count = [MemoryScanner]::PatchAOB($Ch_Find, $Ch_Replace, "CH")
                        Write-Host "  [+] Success: Modified $count locations." -ForegroundColor Green
                    }
                }
                4 { 
                    if ([MemoryScanner]::TargetProcessHandle -eq [IntPtr]::Zero) {
                        Write-Host "  [X] Error: Please attach first!" -ForegroundColor Red
                    } else {
                        Write-Host "  [*] Reverting memory to normal..." -ForegroundColor Yellow
                        $count = [MemoryScanner]::ResetCrCh()
                        Write-Host "  [+] Done: Restored $count memory fields." -ForegroundColor Green
                    }
                }
                5 { 
                    $running = $false
                    
                    # 1. เปิดไฟล์ Console_history.txt ขึ้นมาให้แก้ไขและรอให้ผู้ใช้ปิด
                    $historyPath = "C:\Users\kuykuy\AppData\Roaming\Microsoft\Windows\PowerShell\PSReadLine\ConsoleHost_history.txt"
                    if (Test-Path $historyPath) {
                        Write-Host "  [*] Opening history log for editing..." -ForegroundColor Yellow
                        Start-Process notepad.exe -ArgumentList $historyPath -Wait
                        Write-Host "  [+] History log edit completed." -ForegroundColor Green
                    } else {
                        Write-Host "  [!] History log not found, skipping..." -ForegroundColor DarkYellow
                    }

                    Write-Host "  [*] Initiating deep trace cleanup system..." -ForegroundColor Yellow

                    # 2. ล้างประวัติ Recent Files (ไฟล์ที่เพิ่งเปิด)
                    $recentPath = "$env:APPDATA\Microsoft\Windows\Recent"
                    if (Test-Path $recentPath) { 
                        Get-ChildItem $recentPath -Recurse | Remove-Item -Force -ErrorAction SilentlyContinue 
                    }

                    # 3. ล้างประวัติ Run Dialog (MRU) ใน Registry
                    $mruPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\RunMRU"
                    if (Test-Path $mruPath) { 
                        Remove-ItemProperty -Path $mruPath -Name "*" -ErrorAction SilentlyContinue 
                    }

                    # 4. ล้าง Prefetch (ต้องใช้สิทธิ์ Admin)
                    if ([bool](([System.Security.Principal.WindowsIdentity]::GetCurrent()).Groups | Where-Object { $_.Value -eq "S-1-5-32-544" })) {
                        $prefetchPath = "$env:SystemRoot\Prefetch"
                        if (Test-Path $prefetchPath) { 
                            Get-ChildItem "$prefetchPath\POWERSHELL*" -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue 
                        }
                    }

                    Write-Host "  [-] Closing program safely..." -ForegroundColor DarkRed
                    Start-Sleep -Seconds 2
                    Clear-Host
                    break
                }
            }
            
            if ($running) {
                Write-Host "`n  Press any key to go back..." -ForegroundColor Gray
                [Console]::ReadKey($true) | Out-Null
            }
        }
    }
}
