@echo off
setlocal DisableDelayedExpansion
title Cai dat bong bong VGD AI Chat cho SketchUp, 3ds Max, AutoCAD
rem Chep khung chat, Ruby kem theo va hai phan noi vao thu muc cua nguoi dung. Khong can quyen quan tri, khong tai gi ve.
rem Cua so khung chat duoc bien dich ngay tren may nay bang csc.exe co san trong Windows.
rem CAI_DAT.BAT /im: khong dung lai cho bam phim (dung khi test).

cd /d "%~dp0"
if not exist "khung\app\khung.rb" goto chua_giai_nen
if not exist "khung\ruby\bin\rubyw.exe" goto chua_giai_nen
if not exist "3dsmax\PackageContents.xml" goto chua_giai_nen
if not exist "autocad\CAI_DAT.BAT" goto chua_giai_nen
if not defined LOCALAPPDATA goto khong_ghi
if not defined APPDATA goto khong_ghi

set "CSC=%WINDIR%\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if not exist "%CSC%" goto khong_csc
set "DICH=%LOCALAPPDATA%\Programs\VGD_AI_Chat"
set "MAX=%APPDATA%\Autodesk\ApplicationPlugins\VGD_3dsMax_MCP"

rem Bo dau "tai tu mang" cua Windows, khong thi .NET khong chiu nap tep dll
set "NGUON=%~dp0."
powershell -NoProfile -NonInteractive -Command "Get-ChildItem -LiteralPath $env:NGUON -Recurse -File | Unblock-File" >nul 2>&1

rem Bong bong dang chay thi bao no tu tat, vi dang chay thi khong thay tep duoc
powershell -NoProfile -NonInteractive -Command "try { [Threading.EventWaitHandle]::OpenExisting('VGD_AI_Chat_tat').Set(); Start-Sleep 5 } catch { }" >nul 2>&1

echo Dang chep khung chat...
if not exist "%DICH%" mkdir "%DICH%"
if not exist "%DICH%" goto khong_ghi
rem Phien cu dang mo thi doi ten tep exe, lan cai sau don
del /q "%DICH%\cu_*.exe" >nul 2>&1
for %%T in (ruby app chat giay_phep) do (
  robocopy "khung\%%T" "%DICH%\%%T" /MIR /R:2 /W:1 /NFL /NDL /NJH /NJS /NP >nul
  if errorlevel 8 goto dang_mo
)
robocopy "khung" "%DICH%" *.dll /R:2 /W:1 /NFL /NDL /NJH /NJS /NP >nul
if errorlevel 8 goto dang_mo

echo Dang tao cua so khung chat...
"%CSC%" /nologo /langversion:5 /codepage:65001 /optimize+ /target:winexe /platform:x64 /out:"%DICH%\moi.exe" /r:System.dll,System.Core.dll,System.Drawing.dll,System.Windows.Forms.dll,System.Web.Extensions.dll /r:"%DICH%\Microsoft.Web.WebView2.Core.dll" /r:"%DICH%\Microsoft.Web.WebView2.WinForms.dll" cua_so\Khung.cs
if errorlevel 1 goto loi_tao
if exist "%DICH%\VGD_AI_Chat.exe" ren "%DICH%\VGD_AI_Chat.exe" "cu_%RANDOM%%RANDOM%.exe"
if exist "%DICH%\VGD_AI_Chat.exe" goto dang_mo
ren "%DICH%\moi.exe" "VGD_AI_Chat.exe"
if errorlevel 1 goto dang_mo
del /q "%DICH%\cu_*.exe" >nul 2>&1

echo Dang cai phan noi 3ds Max...
robocopy "3dsmax" "%MAX%" /E /R:2 /W:1 /NFL /NDL /NJH /NJS /NP >nul
if errorlevel 8 goto dang_mo

echo Dang cai phan noi AutoCAD...
call "autocad\CAI_DAT.BAT" /im
if errorlevel 1 goto hong

echo.
echo DA CAI XONG bong bong VGD AI Chat, dung chung cho SketchUp, 3ds Max va AutoCAD.
echo 1. Dong SketchUp, 3ds Max, AutoCAD neu dang mo, roi mo lai.
echo 2. Mo bong bong tu phan mem nao cung duoc: SketchUp bam nut VGD AI Chat, 3ds Max vao menu VGD, AutoCAD go VGDCHAT.
echo 3. AutoCAD hoi ve tep vgd_mcp.lsp thi chon Always Load.
if /i "%~1"=="/im" exit /b 0
echo.
pause
exit /b 0

:chua_giai_nen
echo CHUA CAI: thieu tep. Bam chuot phai vao tep zip, chon Extract All, roi chay CAI_DAT.BAT trong thu muc vua giai nen.
goto hong
:khong_csc
echo CHUA CAI: may nay thieu .NET Framework 4 cua Windows. Bat trong Settings, muc Optional features, roi chay lai.
goto hong
:loi_tao
echo CHUA CAI: khong tao duoc cua so khung chat. Chup man hinh nay gui lai.
goto hong
:dang_mo
echo CHUA CAI XONG: khung chat dang mo nen khong thay tep duoc. Dong SketchUp, 3ds Max, AutoCAD, cho nua phut roi chay lai.
goto hong
:khong_ghi
echo CHUA CAI: khong ghi duoc vao thu muc cua ban.
goto hong
:hong
if /i "%~1"=="/im" exit /b 1
echo.
pause
exit /b 1
