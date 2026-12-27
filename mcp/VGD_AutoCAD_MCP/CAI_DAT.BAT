@echo off
setlocal DisableDelayedExpansion
title Cai dat VGD AutoCAD MCP
rem Bien dich chuong trinh ngay tren may nay bang csc.exe co san trong Windows, chep vao thu muc cua nguoi dung. Khong can quyen quan tri, khong tai gi ve.
rem CAI_DAT.BAT /im: khong mo bang dieu khien, khong dung lai cho bam phim (dung khi test).

cd /d "%~dp0"
if not exist "src\Program.cs" goto chua_giai_nen
if not exist "VGD_AutoCAD_MCP.bundle\Contents\vgd_mcp.lsp" goto chua_giai_nen

set "CSC=%WINDIR%\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if not exist "%CSC%" set "CSC=%WINDIR%\Microsoft.NET\Framework\v4.0.30319\csc.exe"
if not exist "%CSC%" goto khong_csc

set "DICH=%LOCALAPPDATA%\VGD_AutoCAD_MCP"
set "GOI=%APPDATA%\Autodesk\ApplicationPlugins\VGD_AutoCAD_MCP.bundle"
if not exist "%DICH%" mkdir "%DICH%"
if not exist "%DICH%" goto khong_ghi
if not exist "%GOI%\Contents" mkdir "%GOI%\Contents"
if not exist "%GOI%\Contents" goto khong_ghi

echo Dang tao chuong trinh...
"%CSC%" /nologo /langversion:5 /codepage:65001 /optimize+ /target:winexe /out:"%DICH%\moi.exe" /r:System.dll,System.Core.dll,System.Drawing.dll,System.Windows.Forms.dll,System.Web.Extensions.dll,System.IO.Compression.dll /resource:src\huong_dan.md,huong_dan.md src\*.cs
if errorlevel 1 goto loi_tao

rem Claude co the dang chay ban cu: khong xoa duoc thi doi ten, lan cai sau don
del /q "%DICH%\cu_*.exe" >nul 2>&1
if exist "%DICH%\VGD_AutoCAD_MCP.exe" ren "%DICH%\VGD_AutoCAD_MCP.exe" "cu_%RANDOM%%RANDOM%.exe"
if exist "%DICH%\VGD_AutoCAD_MCP.exe" goto khong_ghi
ren "%DICH%\moi.exe" "VGD_AutoCAD_MCP.exe"
if errorlevel 1 goto khong_ghi
del /q "%DICH%\cu_*.exe" >nul 2>&1

rem type chu khong copy, de bo dau "tai tu mang" cua Windows
type "VGD_AutoCAD_MCP.bundle\PackageContents.xml" > "%GOI%\PackageContents.xml"
if errorlevel 1 goto khong_ghi
type "VGD_AutoCAD_MCP.bundle\Contents\vgd_mcp.lsp" > "%GOI%\Contents\vgd_mcp.lsp"
if errorlevel 1 goto khong_ghi

echo.
echo DA CAI XONG.
echo 1. Dong AutoCAD neu dang mo, roi mo lai.
echo 2. AutoCAD hoi ve tep vgd_mcp.lsp thi chon Always Load.
echo 3. Trong bang vua hien: bat "Cho Claude ket noi", roi bam noi.
echo Lan sau muon mo bang nay thi go lenh VGDMCP trong AutoCAD.
if /i "%~1"=="/im" exit /b 0
start "" "%DICH%\VGD_AutoCAD_MCP.exe"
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
echo CHUA CAI: khong tao duoc chuong trinh. Chup man hinh nay gui lai.
goto hong
:khong_ghi
echo CHUA CAI: khong ghi duoc vao thu muc cua ban. Dong AutoCAD va app Claude roi chay lai.
goto hong
:hong
if /i "%~1"=="/im" exit /b 1
echo.
pause
exit /b 1
