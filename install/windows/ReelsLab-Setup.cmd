@echo off
rem ReelsLab: bam dup file nay de cai ReelsLab tren Windows 10/11.
rem Chay install.ps1 (cung thu muc) voi ExecutionPolicy Bypass chi cho tien trinh nay (khong doi cau hinh may).
rem Khong co install.ps1 ben canh (chi tai rieng file .cmd) thi tai tu nhanh main cua genrang123/reelslab
rem qua GitHub CLI (gh api, ho tro repo rieng tu), roi du phong URL raw cong khai neu repo mo.
rem Tham so them truyen thang cho install.ps1, vd: ReelsLab-Setup.cmd -DryRun
setlocal
chcp 65001 >nul
set "PS1=%~dp0install.ps1"
set "DOWNLOADED=0"
if exist "%PS1%" goto :run

set "PS1=%TEMP%\reelslab-install.ps1"
set "TMP_PS1=%TEMP%\reelslab-install.ps1.tmp"
if exist "%PS1%" del /f /q "%PS1%" >nul 2>&1
if exist "%PS1%" goto :err_locked_ps1
if exist "%TMP_PS1%" del /f /q "%TMP_PS1%" >nul 2>&1
if exist "%TMP_PS1%" goto :err_locked_tmp

set "DL_OK=0"
set "GH_EXE="
for /f "delims=" %%G in ('where gh 2^>nul') do if not defined GH_EXE set "GH_EXE=%%G"
if not defined GH_EXE if exist "%ProgramFiles%\GitHub CLI\gh.exe" set "GH_EXE=%ProgramFiles%\GitHub CLI\gh.exe"
if not defined GH_EXE if exist "%LOCALAPPDATA%\Programs\GitHub CLI\gh.exe" set "GH_EXE=%LOCALAPPDATA%\Programs\GitHub CLI\gh.exe"

if not defined GH_EXE goto :try_public
call "%GH_EXE%" api -H "Accept: application/vnd.github.raw+json" "repos/genrang123/reelslab/contents/install/windows/install.ps1?ref=main" <nul > "%TMP_PS1%" 2>nul
if errorlevel 1 goto :try_public
call :validate_tmp
if errorlevel 1 goto :try_public
set "DL_OK=1"
goto :dl_done

:try_public
if exist "%TMP_PS1%" del /f /q "%TMP_PS1%" >nul 2>&1
powershell -NoProfile -ExecutionPolicy Bypass -Command "$ProgressPreference='SilentlyContinue'; try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12; Invoke-WebRequest -UseBasicParsing -Uri 'https://raw.githubusercontent.com/genrang123/reelslab/main/install/windows/install.ps1' -OutFile (Join-Path $env:TEMP 'reelslab-install.ps1.tmp') } catch { exit 1 }" <nul >nul 2>&1
if errorlevel 1 goto :dl_done
call :validate_tmp
if not errorlevel 1 set "DL_OK=1"

:dl_done
if not "%DL_OK%"=="1" goto :err_download

move /y "%TMP_PS1%" "%PS1%" >nul 2>&1
if errorlevel 1 goto :err_move
if not exist "%PS1%" goto :err_missing
set "DOWNLOADED=1"

:run
powershell -NoProfile -ExecutionPolicy Bypass -File "%PS1%" %*
set "CODE=%ERRORLEVEL%"
if "%DOWNLOADED%"=="1" if exist "%PS1%" del /f /q "%PS1%" >nul 2>&1
echo.
pause
exit /b %CODE%

:validate_tmp
powershell -NoProfile -ExecutionPolicy Bypass -Command "$p = Join-Path $env:TEMP 'reelslab-install.ps1.tmp'; if (-not (Test-Path -LiteralPath $p -PathType Leaf)) { exit 1 }; $b = [System.IO.File]::ReadAllBytes($p); if ($b.Length -lt 512) { exit 1 }; $o = 0; if ($b.Length -ge 3 -and $b[0] -eq 0xEF -and $b[1] -eq 0xBB -and $b[2] -eq 0xBF) { $o = 3 }; $t = [System.Text.Encoding]::UTF8.GetString($b, $o, $b.Length - $o); $s = $t.TrimStart(); if ($s.StartsWith('{') -or $s.StartsWith('<')) { exit 1 }; if ($t -notmatch '(?m)^param\(' -or $t -notmatch 'function Invoke-Main') { exit 1 }; exit 0" <nul >nul 2>&1
exit /b %ERRORLEVEL%

:err_locked_ps1
echo.
echo [X] Khong xoa duoc file bo cai cu trong %%TEMP%%. Hay dong tien trinh dang dung roi thu lai.
pause
exit /b 1

:err_locked_tmp
echo.
echo [X] Khong xoa duoc file tam cu trong %%TEMP%%. Hay dong tien trinh dang dung roi thu lai.
pause
exit /b 1

:err_download
if exist "%TMP_PS1%" del /f /q "%TMP_PS1%" >nul 2>&1
if exist "%PS1%" del /f /q "%PS1%" >nul 2>&1
echo.
echo [X] Khong tai duoc bo cai tu GitHub (genrang123/reelslab, nhanh main).
echo     Voi repo rieng tu, hay cai GitHub CLI (gh) roi dang nhap:
echo       gh auth login
echo       gh auth setup-git
echo     Hoac clone repo roi chay truc tiep:
echo       gh repo clone genrang123/reelslab ReelsLab
pause
exit /b 1

:err_move
if exist "%TMP_PS1%" del /f /q "%TMP_PS1%" >nul 2>&1
echo.
echo [X] Khong luu duoc file bo cai tam vao %%TEMP%%.
pause
exit /b 1

:err_missing
echo.
echo [X] Khong tim thay file bo cai sau khi tai.
pause
exit /b 1
