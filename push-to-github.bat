@echo off
setlocal enabledelayedexpansion
title CallPrefixBlocker - Push len GitHub

echo.
echo ============================================================
echo    PUSH "CHAN DAU SO" LEN GITHUB DE BUILD .IPA
echo ============================================================
echo.

set "SRC_DIR=C:\Users\PC\.gemini\antigravity\scratch\CallPrefixBlocker"

if not exist "%SRC_DIR%\.git" (
    echo [LOI] Khong tim thay du an goc tai:
    echo       %SRC_DIR%
    echo.
    pause
    exit /b 1
)

echo Nhap TEN TAI KHOAN GitHub cua ban (vi du: nguyenvana):
set /p GITHUB_USER=

if "%GITHUB_USER%"=="" (
    echo [LOI] Chua nhap username.
    pause
    exit /b 1
)

echo.
echo ============================================================
echo   Tai khoan: %GITHUB_USER%
echo   Repo     : https://github.com/%GITHUB_USER%/CallPrefixBlocker
echo ============================================================
echo.
echo LUU Y: Ban phai da tao repo trong ten "CallPrefixBlocker"
echo tren GitHub truoc khi chay script nay.
echo.
echo   Neu chua: mo https://github.com/new
echo   - Repository name: CallPrefixBlocker
echo   - KHONG tick "Add a README file"
echo   - Bam Create repository
echo.
pause

cd /d "%SRC_DIR%"

git remote remove origin >nul 2>&1
git remote add origin https://github.com/%GITHUB_USER%/CallPrefixBlocker.git

git add -A
git -c user.name="CallPrefixBlocker User" -c user.email="user@local" commit -m "Build iPhone IPA" >nul 2>&1

echo.
echo ------------------------------------------------------------
echo  DANG PUSH. Khi GitHub hoi:
echo    Username : %GITHUB_USER%
echo    Password : DAN PERSONAL ACCESS TOKEN (dang ghp_...)
echo               KHONG phai mat khau tai khoan!
echo ------------------------------------------------------------
echo.

git push -u origin main

if !ERRORLEVEL! NEQ 0 (
    echo.
    echo ============================================================
    echo   PUSH THAT BAI
    echo ============================================================
    echo.
    echo   Nguyen nhan thuong gap:
    echo.
    echo   1. Repo chua ton tai tren GitHub
    echo      Tao tai https://github.com/new  (ten: CallPrefixBlocker)
    echo.
    echo   2. Chua co Personal Access Token
    echo      https://github.com/settings/tokens/new
    echo      - Note: CallPrefixBlocker, Expiration: 90 days
    echo      - Tick o "repo"  (BAT BUOC)
    echo      - Generate token, COPY ngay
    echo.
    echo   3. Da nhap mat khau thay vi token
    echo      GitHub khong cho push bang mat khau. Phai dung token.
    echo.
    pause
    exit /b 1
)

echo.
echo ============================================================
echo   PUSH THANH CONG!
echo ============================================================
echo.
echo   Buoc tiep theo:
echo.
echo   1. Trang build (tu dong mo trong trinh duyet):
echo      https://github.com/%GITHUB_USER%/CallPrefixBlocker/actions
echo.
echo   2. Doi ~3 phut cho workflow "Build iPhone IPA" xong
echo      (dau tich xanh)
echo.
echo   3. Cuon xuong cuoi trang, muc "Artifacts"
echo      Tai "CallPrefixBlocker-IPA"
echo.
echo   4. Giai nen, lay file:
echo      CallPrefixBlocker-FreeAppleID.ipa
echo.
echo   5. Cai len iPhone bang Sideloadly
echo      (xem HUONG-DAN-CAI-DAT.md)
echo.

start "" "https://github.com/%GITHUB_USER%/CallPrefixBlocker/actions"

pause
