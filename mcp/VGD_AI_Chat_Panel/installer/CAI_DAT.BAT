@echo off
setlocal DisableDelayedExpansion
title Cai dat VGD AI Chat cho SketchUp, 3ds Max, AutoCAD
rem Mot lan bam cai het: plugin cho moi ban SketchUp tu 2022, bong bong chat chung, phan noi 3ds Max va AutoCAD. Khong can quyen quan tri, khong tai gi ve.
rem Chi ghi vao thu muc cua nguoi dung. Phan nao hong thi bao phan do, may phan con lai van cai.
rem CAI_DAT.BAT /im: khong dung lai cho bam phim (dung khi test).
rem VGD_PHAN: nut Cap nhat trong khung chat (app\cap_nhat\cai.rb) dat, chi cai cac phan ghi trong do: bb su max cad. Khung chat da xem phan mem nao dang mo.

cd /d "%~dp0tep_cai" 2>nul || goto chua_giai_nen
for %%F in (khung\app\khung.rb khung\chat\main.rb khung\ruby\bin\rubyw.exe khung\nghe\VGD_nghe.exe khung\doc\VGD_doc.exe cua_so\Khung.cs cua_so\PhanMem.cs cua_so\ChupVung.cs cua_so\ThongBao.cs cua_so\ManHinh.cs cua_so\GhepPhim.cs cua_so\VGD_AI_Chat.ico sketchup\vgd_ai_chat.rb 3dsmax\PackageContents.xml autocad\CAI_DAT.BAT) do if not exist "%%F" goto chua_giai_nen
if not defined LOCALAPPDATA goto khong_ghi
if not defined APPDATA goto khong_ghi

set "LAM_bb=" & set "LAM_su=" & set "LAM_max=" & set "LAM_cad="
if defined VGD_PHAN (for %%P in (%VGD_PHAN%) do set "LAM_%%P=1") else for %%P in (bb su max cad) do set "LAM_%%P=1"
if defined VGD_PHAN goto cai

rem Phan mem dang mo thi khong tu tat, de nguoi dung luu bai da
:xem_dang_mo
set "MO="
call :xem SketchUp.exe "SketchUp"
call :xem 3dsmax.exe "3ds Max"
call :xem acad.exe "AutoCAD"
call :xem acadlt.exe "AutoCAD LT"
if not defined MO goto cai
echo CHUA CAI: dang mo %MO:~2%.
if /i "%~1"=="/im" exit /b 2
echo Luu bai, dong het may phan mem do, roi bam phim bat ky de cai tiep. Chua muon cai thi dong cua so nay.
pause >nul
goto xem_dang_mo

:cai
set "CSC=%WINDIR%\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
set "DICH=%LOCALAPPDATA%\Programs\VGD_AI_Chat"
set "MAX=%APPDATA%\Autodesk\ApplicationPlugins\VGD_3dsMax_MCP"
set "CHEP=/R:2 /W:1 /NFL /NDL /NJH /NJS /NP"
set "SU_XONG=" & set "SU_HONG=" & set "SU_CU=" & set "MAX_CO=" & set "CAD_CO=" & set "HONG="

rem Bo dau "tai tu mang" cua Windows, khong thi .NET khong chiu nap tep dll
set "NGUON=%~dp0tep_cai"
powershell -NoProfile -NonInteractive -Command "Get-ChildItem -LiteralPath $env:NGUON -Recurse -File | Unblock-File" >nul 2>&1

rem Bong bong dang chay thi bao no tu tat, vi dang chay thi khong thay tep duoc
if defined LAM_bb powershell -NoProfile -NonInteractive -Command "try { [Threading.EventWaitHandle]::OpenExisting('VGD_AI_Chat_tat').Set(); Start-Sleep 5 } catch { }" >nul 2>&1

echo Dang cai cho SketchUp...
if defined LAM_su for /L %%N in (2022,1,2035) do call :sketchup %%N
echo Dang cai bong bong chat...
set "LOI=" & set "ICON_LOI="
if defined LAM_bb call :bong_bong
if defined LOI set "HONG=1"
set "BB_LOI=%LOI%"
echo Dang cai phan noi 3ds Max...
set "MAX_LOI="
if defined LAM_max robocopy "3dsmax" "%MAX%" /E %CHEP% >nul
if defined LAM_max if errorlevel 8 set "MAX_LOI=khong ghi duoc vao thu muc cua ban" & set "HONG=1"
echo Dang cai phan noi AutoCAD...
set "CAD_LOI="
set "GHI=%TEMP%\vgd_cai_autocad.txt"
if defined LAM_cad call "autocad\CAI_DAT.BAT" /im >"%GHI%" 2>&1
if defined LAM_cad if errorlevel 1 set "CAD_LOI=1" & set "HONG=1"
if defined VGD_PHAN goto xong_phan
for /L %%N in (2022,1,2035) do call :tim_autodesk %%N

echo.
if defined HONG (echo CO PHAN CHUA CAI DUOC, xem duoi day.) else echo DA CAI XONG VGD AI Chat.
rem Bien rong ma cat chu thi cmd doc sai ca dong, nen cat truoc, moi dong mot bien
if defined SU_XONG set "SU_XONG=%SU_XONG:~2%"
if defined SU_HONG set "SU_HONG=%SU_HONG:~2%"
if defined SU_CU set "SU_CU=%SU_CU:~2%"
if defined MAX_CO set "MAX_CO=%MAX_CO:~2%"
if defined CAD_CO set "CAD_CO=%CAD_CO:~2%"
if defined SU_XONG echo - SketchUp: xong, ban %SU_XONG%.
if defined SU_HONG echo - SketchUp: CHUA CAI DUOC ban %SU_HONG%, khong ghi duoc vao thu muc Plugins.
if not defined SU_XONG if not defined SU_HONG echo - SketchUp: khong thay ban nao tu 2022 tren may.
if defined BB_LOI (echo - Bong bong chat: CHUA CAI DUOC, %BB_LOI%.) else echo - Bong bong chat: xong.
if defined ICON_LOI echo - Bieu tuong ngoai man hinh: CHUA TAO DUOC. Mo bong bong tu phan mem van duoc.
if defined MAX_LOI echo - 3ds Max: CHUA CAI DUOC, %MAX_LOI%.
if not defined MAX_LOI if defined MAX_CO echo - 3ds Max: xong, ban %MAX_CO%.
if not defined MAX_LOI if not defined MAX_CO echo - 3ds Max: khong thay ban nao tu 2022 tren may. Phan noi da chep san, cai 3ds Max sau van dung duoc.
if defined CAD_LOI echo - AutoCAD: CHUA CAI DUOC, may phan khac khong bi anh huong:
if defined CAD_LOI type "%GHI%"
if not defined CAD_LOI if defined CAD_CO echo - AutoCAD: xong, ban %CAD_CO%.
if not defined CAD_LOI if not defined CAD_CO echo - AutoCAD: khong thay ban nao tu 2022, hoac LT tu 2024, tren may. Phan noi da chep san, cai AutoCAD sau van dung duoc.
del /q "%GHI%" >nul 2>&1
echo.
if defined SU_CU echo CAN GO BAN CU: SketchUp %SU_CU% con VGD Claude Chat. Vao Extensions, Extension Manager, go VGD Claude Chat roi mo lai SketchUp. Chua go thi khung chat moi chua chay.
if defined HONG echo Chup man hinh nay gui lai.
if not defined BB_LOI if not defined ICON_LOI echo Bam bieu tuong VGD AI Chat ngoai man hinh de mo khung chat, khoi mo phan mem truoc.
echo Mo tu phan mem nao cung duoc: SketchUp bam nut VGD AI Chat, 3ds Max vao menu VGD, AutoCAD go VGDCHAT.
echo AutoCAD hoi ve tep vgd_mcp.lsp thi chon Always Load.
if defined HONG goto hong
if /i "%~1"=="/im" exit /b 0
echo.
pause
exit /b 0

:xong_phan
if defined SU_HONG echo SketchUp hong: %SU_HONG%
if defined BB_LOI echo Bong bong hong: %BB_LOI%
if defined MAX_LOI echo 3ds Max hong: %MAX_LOI%
if defined CAD_LOI type "%GHI%"
del /q "%GHI%" >nul 2>&1
if defined HONG exit /b 1
exit /b 0

rem ---- tung viec

:xem
tasklist /fi "imagename eq %~1" /nh 2>nul | "%SystemRoot%\System32\find.exe" /i "%~1" >nul
if not errorlevel 1 set "MO=%MO%, %~2"
exit /b 0

rem SketchUp nam %1. Chi thay dung tep nap va thu muc vgd_ai_chat, plugin khac trong Plugins khong dung toi
:sketchup
set "SU=%APPDATA%\SketchUp\SketchUp %1\SketchUp"
if not exist "%SU%\" if not exist "%ProgramFiles%\SketchUp\SketchUp %1\SketchUp.exe" if not exist "%ProgramFiles%\SketchUp\SketchUp %1\SketchUp\SketchUp.exe" exit /b 0
if not exist "%SU%\Plugins" mkdir "%SU%\Plugins" 2>nul
rem Plugin va bong bong dung chung mot bo ma: khung\chat
robocopy "khung\chat" "%SU%\Plugins\vgd_ai_chat" /MIR %CHEP% >nul
if errorlevel 8 goto su_hong
copy /y "sketchup\vgd_ai_chat.rb" "%SU%\Plugins\vgd_ai_chat.rb" >nul 2>&1
if errorlevel 1 goto su_hong
set "SU_XONG=%SU_XONG%, %1"
if exist "%SU%\Plugins\vgd_claude_chat.rb" set "SU_CU=%SU_CU%, %1"
exit /b 0
:su_hong
set "SU_HONG=%SU_HONG%, %1"
set "HONG=1"
exit /b 0

rem Cua so duoc bien dich ngay tren may nay bang csc.exe co san trong Windows
:bong_bong
if not exist "%CSC%" set "LOI=may nay thieu .NET Framework 4, bat trong Settings, muc Optional features" & exit /b 0
if not exist "%DICH%" mkdir "%DICH%" 2>nul
if not exist "%DICH%" set "LOI=khong ghi duoc vao thu muc cua ban" & exit /b 0
rem Phien cu dang mo thi doi ten tep exe, lan cai sau don
del /q "%DICH%\cu_*.exe" >nul 2>&1
for %%T in (ruby app chat nghe doc giay_phep) do (
  robocopy "khung\%%T" "%DICH%\%%T" /MIR %CHEP% >nul
  if errorlevel 8 goto bb_dang_mo
)
robocopy "khung" "%DICH%" *.dll %CHEP% >nul
if errorlevel 8 goto bb_dang_mo
"%CSC%" /nologo /langversion:5 /codepage:65001 /optimize+ /target:winexe /platform:x64 /win32icon:cua_so\VGD_AI_Chat.ico /out:"%DICH%\moi.exe" /r:System.dll,System.Core.dll,System.Drawing.dll,System.Windows.Forms.dll,System.Web.Extensions.dll /r:"%DICH%\Microsoft.Web.WebView2.Core.dll" /r:"%DICH%\Microsoft.Web.WebView2.WinForms.dll" cua_so\Khung.cs cua_so\PhanMem.cs cua_so\ChupVung.cs cua_so\ThongBao.cs cua_so\ManHinh.cs cua_so\GhepPhim.cs
if errorlevel 1 set "LOI=khong tao duoc cua so" & exit /b 0
if exist "%DICH%\VGD_AI_Chat.exe" ren "%DICH%\VGD_AI_Chat.exe" "cu_%RANDOM%%RANDOM%.exe"
if exist "%DICH%\VGD_AI_Chat.exe" goto bb_dang_mo
ren "%DICH%\moi.exe" "VGD_AI_Chat.exe"
if errorlevel 1 goto bb_dang_mo
del /q "%DICH%\cu_*.exe" >nul 2>&1
rem Cap nhat thi bieu tuong cu van dung; nguoi dung da xoa no thi khong dat lai
if defined VGD_PHAN exit /b 0
start "" /wait "%DICH%\VGD_AI_Chat.exe" bieu_tuong
if errorlevel 1 set "ICON_LOI=1"
exit /b 0
:bb_dang_mo
set "LOI=bong bong dang chay nen khong thay tep duoc, cho nua phut roi chay lai"
exit /b 0

rem Chi de bao da cai cho ban nao. 3ds Max 2022 ghi trong registry la 24.0
:tim_autodesk
set /a SO=%1-1998
set "CO="
if exist "%ProgramFiles%\Autodesk\3ds Max %1\3dsmax.exe" set "CO=1"
if not defined CO reg query "HKLM\SOFTWARE\Autodesk\3dsMax\%SO%.0" /v Installdir >nul 2>&1 && set "CO=1"
if defined CO set "MAX_CO=%MAX_CO%, %1"
set "CO="
if exist "%ProgramFiles%\Autodesk\AutoCAD %1\acad.exe" set "CO=1"
if not defined CO reg query "HKLM\SOFTWARE\Autodesk\AutoCAD" /s /v ProductName 2>nul | "%SystemRoot%\System32\find.exe" " %1" >nul && set "CO=1"
if defined CO set "CAD_CO=%CAD_CO%, %1"
if %1 LSS 2024 exit /b 0
if exist "%ProgramFiles%\Autodesk\AutoCAD LT %1\acadlt.exe" set "CAD_CO=%CAD_CO%, LT %1"
exit /b 0

:chua_giai_nen
echo CHUA CAI: thieu tep. Bam chuot phai vao tep zip, chon Extract All, roi chay CAI_DAT.BAT trong thu muc vua giai nen.
goto hong
:khong_ghi
echo CHUA CAI: khong ghi duoc vao thu muc cua ban.
goto hong
:hong
if /i "%~1"=="/im" exit /b 1
echo.
pause
exit /b 1
