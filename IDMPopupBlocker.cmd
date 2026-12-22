@set ipbver=1.0
@setlocal DisableDelayedExpansion
@echo off



::============================================================================
::
::   IDM Popup Blocker (IPB)
::
::   Blocks the IDM trial-expired popup.
::
::   [1] Patch   : add the watcher/autostart and starts IDM patched.
::   [2] Test    : Triggers the trial-expired popup and reports whether the
::                 popup appears.
::   [3] Restore : Removes the watcher/autostart and starts IDM unpatched.
::
::   Working files are kept in %LOCALAPPDATA%\IDMPopupBlocker
::
::============================================================================



::  To patch, run the script with "/patch" parameter or change 0 to 1 in below line
set _patch=0

::  To test show popup, run the script with "/test" parameter or change 0 to 1 in below line
set _test=0

::  To restore, run the script with "/restore" parameter or change 0 to 1 in below line
set _restore=0

::  If value is changed in above lines or parameter is used then script will run in unattended mode

::========================================================================================================================================

::  Set Path variable, it helps if it is misconfigured in the system

set "PATH=%SystemRoot%\System32;%SystemRoot%\System32\wbem;%SystemRoot%\System32\WindowsPowerShell\v1.0\"
if exist "%SystemRoot%\Sysnative\reg.exe" (
set "PATH=%SystemRoot%\Sysnative;%SystemRoot%\Sysnative\wbem;%SystemRoot%\Sysnative\WindowsPowerShell\v1.0\;%PATH%"
)

:: Re-launch the script with x64 process if it was initiated by x86 process on x64 bit Windows
:: or with ARM64 process if it was initiated by x86/ARM32 process on ARM64 Windows

set "_cmdf=%~f0"
for %%# in (%*) do (
if /i "%%#"=="r1" set r1=1
if /i "%%#"=="r2" set r2=1
)

if exist %SystemRoot%\Sysnative\cmd.exe if not defined r1 (
setlocal EnableDelayedExpansion
start %SystemRoot%\Sysnative\cmd.exe /c ""!_cmdf!" %* r1"
exit /b
)

:: Re-launch the script with ARM32 process if it was initiated by x64 process on ARM64 Windows

if exist %SystemRoot%\SysArm32\cmd.exe if %PROCESSOR_ARCHITECTURE%==AMD64 if not defined r2 (
setlocal EnableDelayedExpansion
start %SystemRoot%\SysArm32\cmd.exe /c ""!_cmdf!" %* r2"
exit /b
)

::========================================================================================================================================

::  Check LF line ending

pushd "%~dp0"
>nul findstr /v "$" "%~nx0" && (
echo:
echo Error: Script either has LF line ending issue or an empty line at the end of the script is missing.
echo:
ping 127.0.0.1 -n 6 >nul
popd
exit /b
)
popd

::========================================================================================================================================

cls
color 07
title  IDM Popup Blocker %ipbver%

set _args=
set _unattended=0

set _args=%*
if defined _args set _args=%_args:"=%
if defined _args (
for %%A in (%_args%) do (
if /i "%%A"=="/patch" set _patch=1
if /i "%%A"=="/test" set _test=1
if /i "%%A"=="/restore" set _restore=1
)
)

for %%A in (%_patch% %_test% %_restore%) do (if "%%A"=="1" set _unattended=1)

::========================================================================================================================================

set "nul1=1>nul"
set "nul2=2>nul"
set "nul=>nul 2>&1"

set psc=powershell.exe
set "psc32=%SystemRoot%\SysWOW64\WindowsPowerShell\v1.0\powershell.exe"
if not exist "%psc32%" set "psc32=%psc%"

set winbuild=1
for /f "tokens=6 delims=[]. " %%G in ('ver') do set winbuild=%%G

set _NCS=1
if %winbuild% LSS 10586 set _NCS=0
if %winbuild% GEQ 10586 reg query "HKCU\Console" /v ForceV2 %nul2% | find /i "0x0" %nul1% && (set _NCS=0)

if %_NCS% EQU 1 (
for /F %%a in ('echo prompt $E ^| cmd') do set "esc=%%a"
set     "Red="41;97m""
set    "Gray="100;97m""
set   "Green="42;97m""
set    "Blue="44;97m""
set  "_White="40;37m""
set  "_Green="40;92m""
set "_Yellow="40;93m""
) else (
set     "Red="Red" "white""
set    "Gray="Darkgray" "white""
set   "Green="DarkGreen" "white""
set    "Blue="Blue" "white""
set  "_White="Black" "Gray""
set  "_Green="Black" "Green""
set "_Yellow="Black" "Yellow""
)

set "nceline=echo: &echo ==== ERROR ==== &echo:"
set "eline=echo: &call :_color %Red% "==== ERROR ====" &echo:"
set "line=___________________________________________________________________________________________________"

::========================================================================================================================================

if %winbuild% LSS 7600 (
%nceline%
echo Unsupported OS version Detected [%winbuild%].
echo Project is supported only for Windows 7/8/8.1/10/11 and their Server equivalent.
goto done2
)

for %%# in (powershell.exe) do @if "%%~$PATH:#"=="" (
%nceline%
echo Unable to find powershell.exe in the system.
goto done2
)

::========================================================================================================================================

::  Fix for the special characters limitation in path name

set "_batf=%~f0"
set "_batp=%_batf:'=''%"

setlocal EnableDelayedExpansion

::  Check PowerShell

%psc% "$ExecutionContext.SessionState.LanguageMode" | find /i "FullLanguage" %nul1% || (
%eline%
%psc% $ExecutionContext.SessionState.LanguageMode
echo:
echo PowerShell is not working. Aborting...
echo If you have applied restrictions on Powershell then undo those changes.
echo:
goto done2
)

::========================================================================================================================================

if %_restore%==1 goto :_restore
if %_test%==1 goto :_test
if %_patch%==1 goto :_patch

:MainMenu

cls
title  IDM Popup Blocker %ipbver%

echo:
echo:
echo:
echo:
echo:
echo:                IDM Popup Blocker %ipbver%
echo:            ___________________________________________________
echo:
echo:               [1] Patch
echo:               [2] Test Show Popup
echo:               [3] Restore
echo:               _____________________________________________
echo:
echo:               [0] Exit
echo:            ___________________________________________________
echo:
call :_color2 %_White% "             " %_Green% "Enter a menu option in the Keyboard [1,2,3,0]"
choice /C:1230 /N
set _erl=%errorlevel%

if %_erl%==4 exit /b
if %_erl%==3 goto _restore
if %_erl%==2 goto _test
if %_erl%==1 goto _patch
goto :MainMenu

::========================================================================================================================================

:_patch
cls
set "IPB_MODE=PATCH"
goto :_runmode

:_test
cls
set "IPB_MODE=TEST"
goto :_runmode

:_restore
cls
set "IPB_MODE=RESTORE"
goto :_runmode

:_runmode

title  IDM Popup Blocker %ipbver%
set "IPB_SELF=%_batf%"

%psc32% -NoProfile -ExecutionPolicy Bypass -Command "$f=[io.file]::ReadAllText('!_batp!') -split ':psmain\:.*';iex ($f[1])"
set _rc=%errorlevel%

echo:
echo %line%
echo:
if %_rc%==0 goto :_ok
if %_rc%==5 goto :_warn
%eline%
echo Operation failed [%_rc%]. See message above.
goto :done

:_ok
call :_color %Green% "Operation completed."
goto :done

:_warn
call :_color %_Yellow% "Test finished: popup appeared, patch is not active."

:done

echo %line%
echo:
echo:
if %_unattended%==1 (
ping 127.0.0.1 -n 3 %nul1%
exit /b %_rc%
)

call :_color %_Yellow% "Press any key to return..."
pause %nul1%
goto MainMenu

:done2

if %_unattended%==1 (
ping 127.0.0.1 -n 3 %nul1%
exit /b 1
)

echo Press any key to exit...
pause %nul1%
exit /b 1

::========================================================================================================================================

:_color

if %_NCS% EQU 1 (
echo %esc%[%~1%~2%esc%[0m
) else (
%psc% write-host -back '%1' -fore '%2' '%3'
)
exit /b

:_color2

if %_NCS% EQU 1 (
echo %esc%[%~1%~2%esc%[%~3%~4%esc%[0m
) else (
%psc% write-host -back '%1' -fore '%2' '%3' -NoNewline; write-host -back '%4' -fore '%5' '%6'
)
exit /b

::========================================================================================================================================
:psmain:
$ErrorActionPreference = 'Stop'
$mode = $env:IPB_MODE
$self = $env:IPB_SELF
$work = Join-Path $env:LOCALAPPDATA 'IDMPopupBlocker'
$dll  = Join-Path $work 'IDMPopupFix.dll'
$watch = Join-Path $work 'watch_inject.ps1'
$cfile = Join-Path $work 'idmfix_appinit.c'
$runKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$runName = 'IDMPopupFixWatcher'
$ps32 = Join-Path $env:WINDIR 'SysWOW64\WindowsPowerShell\v1.0\powershell.exe'
if (-not (Test-Path -LiteralPath $ps32)) { $ps32 = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe' }

$idmExe = $null
try { $idmExe = (Get-ItemProperty -Path 'HKCU:\Software\DownloadManager' -ErrorAction SilentlyContinue).ExePath } catch {}
if (-not $idmExe -or -not (Test-Path -LiteralPath $idmExe)) { $idmExe = 'C:\Program Files (x86)\Internet Download Manager\IDMan.exe' }
$idmDir = Split-Path -Parent $idmExe

function Write-Head([string]$t) { Write-Host ''; Write-Host ('=== ' + $t + ' ===') -ForegroundColor Cyan }
function Write-Ok([string]$t) { Write-Host ('[OK] ' + $t) -ForegroundColor Green }
function Write-Warn2([string]$t) { Write-Host ('[!] ' + $t) -ForegroundColor Yellow }
function Write-Err([string]$t) { Write-Host ('[X] ' + $t) -ForegroundColor Red }

function Get-Section([string]$text, [string]$begin, [string]$end) {
    $m1 = '(?m)^' + [regex]::Escape($begin) + '\r?$'
    $m2 = '(?m)^' + [regex]::Escape($end) + '\r?$'
    $parts = [regex]::Split($text, $m1, 2)
    if ($parts.Length -lt 2) { return $null }
    $body = [regex]::Split($parts[1], $m2, 2)[0]
    return ($body.Trim("`r","`n") + "`r`n")
}

function Stop-Watcher {
    Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
        Where-Object { $_.CommandLine -like '*watch_inject.ps1*' } |
        ForEach-Object { try { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue } catch {} }
}
function Stop-Idm {
    $procs = Get-Process -Name IDMan -ErrorAction SilentlyContinue
    if (-not $procs) { return }
    foreach ($p in $procs) { try { $p.CloseMainWindow() | Out-Null } catch {} }
    Start-Sleep -Milliseconds 700
    Get-Process -Name IDMan -ErrorAction SilentlyContinue | ForEach-Object { try { Stop-Process -Id $_.Id -Force -ErrorAction SilentlyContinue } catch {} }
    Start-Sleep -Milliseconds 500
}
function Restore-Idmmkb {
    $realKb  = Join-Path $idmDir 'idmmkb_real.dll'
    $proxyKb = Join-Path $idmDir 'idmmkb.dll'
    if (Test-Path -LiteralPath $realKb) {
        try {
            if (Test-Path -LiteralPath $proxyKb) { Remove-Item -LiteralPath $proxyKb -Force }
            Rename-Item -LiteralPath $realKb -NewName 'idmmkb.dll' -Force
            Write-Ok 'Original idmmkb.dll restored.'
        } catch { Write-Warn2 'Old idmmkb.dll proxy leftover could not be removed (ignored).' }
    }
}
function Find-VsCl {
    $pats = @(
        "$env:ProgramFiles\Microsoft Visual Studio\2022\*\VC\Tools\MSVC\*\bin\Hostx64\x86\cl.exe",
        "${env:ProgramFiles(x86)}\Microsoft Visual Studio\2022\*\VC\Tools\MSVC\*\bin\Hostx64\x86\cl.exe",
        "$env:ProgramFiles\Microsoft Visual Studio\2022\*\VC\Tools\MSVC\*\bin\Hostx86\x86\cl.exe",
        "${env:ProgramFiles(x86)}\Microsoft Visual Studio\2022\*\VC\Tools\MSVC\*\bin\Hostx86\x86\cl.exe",
        "$env:ProgramFiles\Microsoft Visual Studio\2019\*\VC\Tools\MSVC\*\bin\Hostx64\x86\cl.exe",
        "${env:ProgramFiles(x86)}\Microsoft Visual Studio\2019\*\VC\Tools\MSVC\*\bin\Hostx64\x86\cl.exe"
    )
    foreach ($pat in $pats) {
        $c = Get-ChildItem -Path $pat -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -First 1
        if ($c) { return $c.FullName }
    }
    return $null
}
function Build-Dll {
    Write-Head 'Build DLL'
    New-Item -ItemType Directory -Force -Path $work | Out-Null
    $text = [IO.File]::ReadAllText($self)
    $csrc = Get-Section $text '::#CSRC_BEGIN' '::#CSRC_END'
    if (-not $csrc) { throw 'C source not found inside the script.' }
    Set-Content -LiteralPath $cfile -Value $csrc -Encoding ASCII
    $cl = Find-VsCl
    if (-not $cl) { throw 'cl.exe (Visual Studio Build Tools) not found. Cannot build DLL.' }
    $msvc = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $cl)))
    $sdkRoot = "${env:ProgramFiles(x86)}\Windows Kits\10"
    if (-not (Test-Path -LiteralPath $sdkRoot)) { $sdkRoot = "$env:ProgramFiles\Windows Kits\10" }
    $incDir = Get-ChildItem -LiteralPath (Join-Path $sdkRoot 'Include') -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^\d+\.' } | Sort-Object Name -Descending | Select-Object -First 1
    $libDir = Get-ChildItem -LiteralPath (Join-Path $sdkRoot 'Lib') -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^\d+\.' } | Sort-Object Name -Descending | Select-Object -First 1
    if (-not $incDir -or -not $libDir) { throw 'Windows SDK 10 not found.' }
    $bat = Join-Path $work 'build.bat'
    $log = Join-Path $work 'build.log'
    $lines = @(
        '@echo off',
        'cd /d "%~dp0"',
        ('set "INCLUDE=' + $msvc + '\include;' + $sdkRoot + '\Include\' + $incDir.Name + '\ucrt;' + $sdkRoot + '\Include\' + $incDir.Name + '\um;' + $sdkRoot + '\Include\' + $incDir.Name + '\shared"'),
        ('set "LIB=' + $msvc + '\lib\x86;' + $sdkRoot + '\Lib\' + $libDir.Name + '\ucrt\x86;' + $sdkRoot + '\Lib\' + $libDir.Name + '\um\x86"'),
        ('set "PATH=' + (Split-Path -Parent $cl) + ';%PATH%"'),
        ('cl /nologo /LD /O1 "' + $cfile + '" /Fe:"' + $dll + '" /link kernel32.lib')
    )
    Set-Content -LiteralPath $bat -Value $lines -Encoding ASCII
    & cmd.exe /c ('"' + $bat + '" > "' + $log + '" 2>&1')
    $code = $LASTEXITCODE
    foreach ($f in @($bat, (Join-Path $work 'idmfix_appinit.obj'), (Join-Path $work 'IDMPopupFix.lib'), (Join-Path $work 'IDMPopupFix.exp'))) {
        Remove-Item -LiteralPath $f -Force -ErrorAction SilentlyContinue
    }
    if ($code -ne 0 -or -not (Test-Path -LiteralPath $dll)) {
        $msg = ''
        try { $msg = (Get-Content -LiteralPath $log -Raw -ErrorAction SilentlyContinue) } catch {}
        Remove-Item -LiteralPath $log -Force -ErrorAction SilentlyContinue
        if ($msg) { $msg = (($msg -replace "`r?`n", ' | ')); if ($msg.Length -gt 400) { $msg = $msg.Substring(0, 400) } }
        throw ('DLL build failed. ' + $msg)
    }
    Remove-Item -LiteralPath $log -Force -ErrorAction SilentlyContinue
    Write-Ok ('DLL built: ' + $dll)
}

Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class IdmInject {
    [DllImport("kernel32.dll", SetLastError=true)] public static extern IntPtr OpenProcess(uint access, bool inherit, int pid);
    [DllImport("kernel32.dll", SetLastError=true)] public static extern IntPtr VirtualAllocEx(IntPtr h, IntPtr addr, IntPtr size, uint allocType, uint protect);
    [DllImport("kernel32.dll", SetLastError=true)] public static extern bool WriteProcessMemory(IntPtr h, IntPtr addr, byte[] buf, IntPtr size, out IntPtr written);
    [DllImport("kernel32.dll", SetLastError=true)] public static extern IntPtr CreateRemoteThread(IntPtr h, IntPtr attrs, IntPtr stackSize, IntPtr start, IntPtr param, uint flags, out IntPtr tid);
    [DllImport("kernel32.dll", SetLastError=true)] public static extern uint WaitForSingleObject(IntPtr h, uint ms);
    [DllImport("kernel32.dll", SetLastError=true)] public static extern bool CloseHandle(IntPtr h);
    [DllImport("kernel32.dll", SetLastError=true)] public static extern IntPtr GetModuleHandle(string name);
    [DllImport("kernel32.dll", SetLastError=true)] public static extern IntPtr GetProcAddress(IntPtr h, string name);
    [DllImport("kernel32.dll", SetLastError=true)] public static extern bool VirtualFreeEx(IntPtr h, IntPtr addr, IntPtr size, uint freeType);
    public static string Inject(int pid, string dllPath) {
        IntPtr h = OpenProcess(0x1F0FFF, false, pid);
        if (h == IntPtr.Zero) return "OpenProcess failed " + Marshal.GetLastWin32Error();
        IntPtr mem = IntPtr.Zero; IntPtr th = IntPtr.Zero;
        try {
            byte[] bytes = System.Text.Encoding.ASCII.GetBytes(dllPath + "\0");
            mem = VirtualAllocEx(h, IntPtr.Zero, (IntPtr)bytes.Length, 0x3000, 0x40);
            if (mem == IntPtr.Zero) return "VirtualAllocEx failed " + Marshal.GetLastWin32Error();
            IntPtr written;
            if (!WriteProcessMemory(h, mem, bytes, (IntPtr)bytes.Length, out written)) return "WriteProcessMemory failed " + Marshal.GetLastWin32Error();
            IntPtr loadLib = GetProcAddress(GetModuleHandle("kernel32.dll"), "LoadLibraryA");
            if (loadLib == IntPtr.Zero) return "GetProcAddress(LoadLibraryA) failed";
            IntPtr tid;
            th = CreateRemoteThread(h, IntPtr.Zero, IntPtr.Zero, loadLib, mem, 0, out tid);
            if (th == IntPtr.Zero) return "CreateRemoteThread failed " + Marshal.GetLastWin32Error();
            uint wr = WaitForSingleObject(th, 8000);
            if (wr != 0) return "WaitForSingleObject code " + wr;
            return "OK";
        } finally {
            if (th != IntPtr.Zero) CloseHandle(th);
            if (mem != IntPtr.Zero) VirtualFreeEx(h, mem, IntPtr.Zero, 0x8000);
            CloseHandle(h);
        }
    }
}
"@

Add-Type @"
using System;
using System.Text;
using System.Runtime.InteropServices;
public static class IdmWin {
    public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);
    [DllImport("user32.dll")] static extern bool EnumWindows(EnumWindowsProc lpEnumFunc, IntPtr lParam);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetWindowText(IntPtr hWnd, StringBuilder sb, int max);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)] static extern int GetClassName(IntPtr hWnd, StringBuilder sb, int max);
    [DllImport("user32.dll")] static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint pid);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);
    public static IntPtr FindMainWindow(uint pid) {
        IntPtr found = IntPtr.Zero;
        EnumWindows(delegate(IntPtr h, IntPtr l) {
            uint p; GetWindowThreadProcessId(h, out p);
            if (p != pid) return true;
            var c = new StringBuilder(64); GetClassName(h, c, c.Capacity);
            var t = new StringBuilder(256); GetWindowText(h, t, t.Capacity);
            if (c.ToString() == "#32770" && t.ToString().StartsWith("Internet Download Manager")) { found = h; return false; }
            return true;
        }, IntPtr.Zero);
        return found;
    }
    public static IntPtr FindPopupWindow(uint pid) {
        IntPtr found = IntPtr.Zero;
        EnumWindows(delegate(IntPtr h, IntPtr l) {
            uint p; GetWindowThreadProcessId(h, out p);
            if (p != pid || !IsWindowVisible(h)) return true;
            var c = new StringBuilder(64); GetClassName(h, c, c.Capacity);
            var t = new StringBuilder(256); GetWindowText(h, t, t.Capacity);
            if (c.ToString() == "#32770" && t.Length == 0) { found = h; return false; }
            return true;
        }, IntPtr.Zero);
        return found;
    }
}
"@

function Start-IdmAndWait {
    Start-Process -FilePath $idmExe | Out-Null
    $deadline = (Get-Date).AddSeconds(12)
    $p = $null
    do {
        Start-Sleep -Milliseconds 300
        $p = Get-Process -Name IDMan -ErrorAction SilentlyContinue | Select-Object -First 1
    } while (-not $p -and (Get-Date) -lt $deadline)
    if (-not $p) { throw 'Failed to start IDM.' }
    Start-Sleep -Milliseconds 1200
    return $p
}

switch ($mode) {
  'PATCH' {
    Write-Head 'PATCH'
    Write-Head 'Stop IDM & watcher'
    Stop-Watcher
    Stop-Idm
    Build-Dll
    Write-Head 'Inject into IDM'
    Restore-Idmmkb
    $p = Start-IdmAndWait
    $r = [IdmInject]::Inject($p.Id, $dll)
    if ($r -ne 'OK') { throw ('DLL injection failed: ' + $r + ' (if IDM is running as administrator, close IDM and run Patch again)') }
    Start-Sleep -Milliseconds 500
    $okMod = $false
    try { $okMod = [bool]((Get-Process -Id $p.Id).Modules | Where-Object { $_.ModuleName -ieq 'IDMPopupFix.dll' }) } catch {}
    if (-not $okMod) { throw 'DLL injected but not detected in the IDM process.' }
    Write-Ok ('DLL injected into IDM pid ' + $p.Id + '; popup routine patched in memory.')

    Write-Head 'Install watcher'
    $text = [IO.File]::ReadAllText($self)
    $wsrc = Get-Section $text '::#WATCH_BEGIN' '::#WATCH_END'
    if (-not $wsrc) { throw 'Watcher script not found inside the script.' }
    Set-Content -LiteralPath $watch -Value $wsrc -Encoding ASCII
    $runVal = '"' + $ps32 + '" -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + $watch + '"'
    Set-ItemProperty -Path $runKey -Name $runName -Value $runVal
    $running = Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like '*watch_inject.ps1*' }
    if (-not $running) {
        Start-Process -FilePath $ps32 -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-WindowStyle','Hidden','-File', $watch) -WindowStyle Hidden | Out-Null
        Write-Ok 'Watcher started in the background.'
    } else { Write-Ok 'Watcher is already running.' }
    Write-Ok 'Watcher autostart registered (HKCU Run).'
    Write-Ok 'PATCH COMPLETE.'
    exit 0
  }
  'TEST' {
    Write-Head 'TEST SHOW POPUP'
    $proc = Get-Process -Name IDMan -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $proc) {
        Write-Warn2 'IDM is not running; starting IDM...'
        $proc = Start-IdmAndWait
        Start-Sleep -Seconds 2
    }
    $hwnd = [IntPtr]::Zero
    $deadline = (Get-Date).AddSeconds(15)
    do {
        $hwnd = [IdmWin]::FindMainWindow([uint32]$proc.Id)
        if ($hwnd -ne [IntPtr]::Zero) { break }
        Start-Sleep -Milliseconds 400
    } while ((Get-Date) -lt $deadline)
    if ($hwnd -eq [IntPtr]::Zero) { throw 'IDM main window not found.' }
    Start-Sleep -Milliseconds 1500
    $ok = [IdmWin]::PostMessage($hwnd, 0x111, [IntPtr]0x14df, [IntPtr](-1))
    if (-not $ok) { throw 'PostMessage failed.' }
    $popup = [IntPtr]::Zero
    $deadline = (Get-Date).AddSeconds(10)
    do {
        Start-Sleep -Milliseconds 500
        $popup = [IdmWin]::FindPopupWindow([uint32]$proc.Id)
        if ($popup -ne [IntPtr]::Zero) { break }
    } while ((Get-Date) -lt $deadline)
    if ($popup -ne [IntPtr]::Zero) {
        Write-Warn2 ('POPUP APPEARED (window 0x' + $popup.ToInt64().ToString('X') + '). Patch is not active / not applied.')
        exit 5
    } else {
        Write-Ok 'NO popup appeared. DLL patch is active.'
        exit 0
    }
  }
  'RESTORE' {
    Write-Head 'RESTORE'
    Stop-Watcher
    Remove-ItemProperty -Path $runKey -Name $runName -ErrorAction SilentlyContinue
    Write-Ok 'Watcher stopped and autostart removed.'
    Stop-Idm
    Restore-Idmmkb
    Start-Process -FilePath $idmExe | Out-Null
    Write-Ok 'IDM restarted without the patch. The trial-expired popup will appear again.'
    exit 0
  }
  default: { Write-Err ('Unknown mode: ' + $mode); exit 2 }
}
:psmain:

::#WATCH_BEGIN
# IDM Popup Blocker watcher (32-bit PowerShell): injects IDMPopupFix.dll into every IDMan.exe process.
$ErrorActionPreference = 'SilentlyContinue'
$dll = Join-Path $env:LOCALAPPDATA 'IDMPopupBlocker\IDMPopupFix.dll'
Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class IdmInjectW {
    [DllImport("kernel32.dll", SetLastError=true)] public static extern IntPtr OpenProcess(uint access, bool inherit, int pid);
    [DllImport("kernel32.dll", SetLastError=true)] public static extern IntPtr VirtualAllocEx(IntPtr h, IntPtr addr, IntPtr size, uint allocType, uint protect);
    [DllImport("kernel32.dll", SetLastError=true)] public static extern bool WriteProcessMemory(IntPtr h, IntPtr addr, byte[] buf, IntPtr size, out IntPtr written);
    [DllImport("kernel32.dll", SetLastError=true)] public static extern IntPtr CreateRemoteThread(IntPtr h, IntPtr attrs, IntPtr stackSize, IntPtr start, IntPtr param, uint flags, out IntPtr tid);
    [DllImport("kernel32.dll", SetLastError=true)] public static extern uint WaitForSingleObject(IntPtr h, uint ms);
    [DllImport("kernel32.dll", SetLastError=true)] public static extern bool CloseHandle(IntPtr h);
    [DllImport("kernel32.dll", SetLastError=true)] public static extern IntPtr GetModuleHandle(string name);
    [DllImport("kernel32.dll", SetLastError=true)] public static extern IntPtr GetProcAddress(IntPtr h, string name);
    [DllImport("kernel32.dll", SetLastError=true)] public static extern bool VirtualFreeEx(IntPtr h, IntPtr addr, IntPtr size, uint freeType);
    public static string Inject(int pid, string dllPath) {
        IntPtr h = OpenProcess(0x1F0FFF, false, pid);
        if (h == IntPtr.Zero) return "err";
        IntPtr mem = IntPtr.Zero; IntPtr th = IntPtr.Zero;
        try {
            byte[] bytes = System.Text.Encoding.ASCII.GetBytes(dllPath + "\0");
            mem = VirtualAllocEx(h, IntPtr.Zero, (IntPtr)bytes.Length, 0x3000, 0x40);
            if (mem == IntPtr.Zero) return "err";
            IntPtr written;
            if (!WriteProcessMemory(h, mem, bytes, (IntPtr)bytes.Length, out written)) return "err";
            IntPtr loadLib = GetProcAddress(GetModuleHandle("kernel32.dll"), "LoadLibraryA");
            if (loadLib == IntPtr.Zero) return "err";
            IntPtr tid;
            th = CreateRemoteThread(h, IntPtr.Zero, IntPtr.Zero, loadLib, mem, 0, out tid);
            if (th == IntPtr.Zero) return "err";
            if (WaitForSingleObject(th, 8000) != 0) return "err";
            return "OK";
        } finally {
            if (th != IntPtr.Zero) CloseHandle(th);
            if (mem != IntPtr.Zero) VirtualFreeEx(h, mem, IntPtr.Zero, 0x8000);
            CloseHandle(h);
        }
    }
}
"@
while ($true) {
    $procs = Get-Process -Name IDMan -ErrorAction SilentlyContinue
    foreach ($p in $procs) {
        $loaded = $false
        try { $loaded = [bool]($p.Modules | Where-Object { $_.ModuleName -ieq 'IDMPopupFix.dll' }) } catch { $loaded = $false }
        if (-not $loaded) {
            $r = [IdmInjectW]::Inject($p.Id, $dll)
            if ($r -eq 'OK') { Start-Sleep -Milliseconds 250 }
        }
    }
    Start-Sleep -Milliseconds 1000
}
::#WATCH_END

::#CSRC_BEGIN
/* IDM trial-popup suppressor, built into a 32-bit DLL (IDMPopupFix.dll) and
 * injected into IDMan.exe by IDMPopupBlocker.cmd (patch) and by the watcher
 * (watch_inject.ps1) on every new IDMan.exe process. For the IDM main module
 * it patches the trial-popup thread routine in memory:
 *   popup thread entry 55 8B EC ...  ->  33 C0 C3 (xor eax,eax; ret)
 *
 * The routine is located from stable trigger command IDs, not a fixed offset:
 *   AnchorPost = 6A 00 68 0B 15 00 00 68 11 01 00 00  (push 0; push 0x150b; push 0x111)
 *   AnchorBuy  = 6A 00 68 48 2B 00 00 68 11 01 00 00  (push 0; push 0x2b48; push 0x111)
 * then walk back to the nearest standard MSVC SEH+security-cookie prologue:
 *   (55 8B EC | 33 C0 C3) 6A FF 68 ?? ?? ?? 00 64 A1 00 00 00 00 50 81 EC
 */
#include <windows.h>
#include <string.h>

static const unsigned char AnchorPost[] = {0x6A,0x00,0x68,0x0B,0x15,0x00,0x00,0x68,0x11,0x01,0x00,0x00};
static const unsigned char AnchorBuy[]  = {0x6A,0x00,0x68,0x48,0x2B,0x00,0x00,0x68,0x11,0x01,0x00,0x00};

static int PrologueState(const unsigned char* b) {
    int isOrig    = (b[0]==0x55 && b[1]==0x8B && b[2]==0xEC);
    int isPatched = (b[0]==0x33 && b[1]==0xC0 && b[2]==0xC3);
    if (!(isOrig || isPatched)) return 0;
    if (b[3]!=0x6A || b[4]!=0xFF || b[5]!=0x68) return 0;
    if (b[9]!=0x00 || b[10]!=0x64 || b[11]!=0xA1) return 0;
    if (b[12]!=0x00 || b[13]!=0x00 || b[14]!=0x00 || b[15]!=0x00) return 0;
    if (b[16]!=0x50 || b[17]!=0x81 || b[18]!=0xEC) return 0;
    return isPatched ? 2 : 1;
}

static int FindFirst(const unsigned char* base, size_t len, const unsigned char* pat, size_t patlen, size_t* out) {
    if (len < patlen) return 0;
    for (size_t i = 0; i + patlen <= len; i++) {
        int ok = 1;
        for (size_t j = 0; j < patlen; j++) if (base[i+j] != pat[j]) { ok = 0; break; }
        if (ok) { *out = i; return 1; }
    }
    return 0;
}

static int CountBuyPushes(const unsigned char* routine) {
    static const unsigned char buy[] = {0x68,0x48,0x2B,0x00,0x00};
    int cnt = 0;
    size_t pos = 0;
    while (FindFirst(routine + pos, 0x200 - pos, buy, sizeof(buy), &pos)) { cnt++; pos += 1; }
    return cnt;
}

static unsigned char* FindRoutineStart(const unsigned char* text, size_t textLen) {
    const unsigned char* anchors[2] = { AnchorPost, AnchorBuy };
    size_t alens[2] = { sizeof(AnchorPost), sizeof(AnchorBuy) };
    for (int a = 0; a < 2; a++) {
        size_t pos = 0;
        while (FindFirst(text + pos, textLen - pos, anchors[a], alens[a], &pos)) {
            long long lo = (long long)pos - 0x400; if (lo < 0) lo = 0;
            long long p  = (long long)pos - 6;    if (p < 0) p = 0;
            while (p >= lo) {
                if ((size_t)p + 19 <= textLen) {
                    int st = PrologueState(text + p);
                    if (st == 1) {
                        unsigned char* r = (unsigned char*)(text + p);
                        if (a == 0 || CountBuyPushes(r) >= 2) return r;
                        break;
                    }
                    if (st == 2) return NULL;
                }
                p--;
            }
            pos += 1;
        }
    }
    return NULL;
}

static void PatchHostPopup(void) {
    HMODULE exe = GetModuleHandleA(NULL);
    if (!exe) return;
    unsigned char* base = (unsigned char*)exe;
    unsigned int e_lfanew = *(unsigned int*)(base + 0x3C);
    unsigned short nsec = *(unsigned short*)(base + e_lfanew + 6);
    unsigned short optsz = *(unsigned short*)(base + e_lfanew + 20);
    unsigned char* sec = base + e_lfanew + 24 + optsz;
    unsigned char* textStart = NULL; size_t textLen = 0;
    for (int i = 0; i < nsec; i++) {
        if (memcmp(sec, ".text", 5) == 0) {
            unsigned int vsize = *(unsigned int*)(sec + 8);
            unsigned int rsize = *(unsigned int*)(sec + 16);
            textStart = base + *(unsigned int*)(sec + 12);
            textLen = (vsize > rsize ? vsize : rsize);
            break;
        }
        sec += 40;
    }
    if (!textStart || textLen == 0) return;

    unsigned char* routine = FindRoutineStart(textStart, textLen);
    if (!routine) return;
    if (routine[0]==0x33 && routine[1]==0xC0 && routine[2]==0xC3) return;

    DWORD old;
    if (VirtualProtect(routine, 3, PAGE_EXECUTE_READWRITE, &old)) {
        routine[0] = 0x33; routine[1] = 0xC0; routine[2] = 0xC3;
        VirtualProtect(routine, 3, old, &old);
    }
}

static void WriteMarker(const char* host) {
    char path[MAX_PATH];
    if (!GetTempPathA(MAX_PATH, path)) return;
    lstrcatA(path, "\\idmfix_appinit_loaded.txt");
    HANDLE h = CreateFileA(path, GENERIC_WRITE, FILE_SHARE_READ, NULL, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, NULL);
    if (h != INVALID_HANDLE_VALUE) {
        DWORD written;
        WriteFile(h, host, (DWORD)strlen(host), &written, NULL);
        WriteFile(h, "\r\n", 2, &written, NULL);
        CloseHandle(h);
    }
}

BOOL WINAPI DllMain(HINSTANCE hinstDLL, DWORD fdwReason, LPVOID lpvReserved) {
    (void)hinstDLL; (void)lpvReserved;
    if (fdwReason == DLL_PROCESS_ATTACH) {
        char host[MAX_PATH];
        if (GetModuleFileNameA(NULL, host, MAX_PATH)) {
            const char* sep = strrchr(host, '\\');
            const char* name = sep ? sep + 1 : host;
            if (_stricmp(name, "IDMan.exe") == 0) {
                PatchHostPopup();
                WriteMarker(host);
            }
        }
    }
    return TRUE;
}
::#CSRC_END
