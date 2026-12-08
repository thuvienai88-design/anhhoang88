@echo off
setlocal
REM ============================================================
REM  Script push CallPrefixBlocker len GitHub de build .ipa tu dong
REM  Dung:  push-to-github.bat  <Ten-tai-khoan-GitHub-cua-ban>
REM  Vi du:  push-to-github.bat  nguyenvana
REM ============================================================

set "REPO_DIR=%~dp0CallPrefixBlocker"
set "GITHUB_USER=%~1"

if "%GITHUB_USER%"=="" (
  echo.
  echo  [LOI] Ban chua nhap ten tai khoan GitHub.
  echo  Cach dung:  push-to-github.bat  ^<ten-tai-khoan-GitHub^>
  echo.
  pause
  exit /b 1
)

if not exist "%REPO_DIR%\.git" (
  echo.
  echo  [LOI] Khong tim thay thu muc du an tai: %REPO_DIR%
  echo.
  pause
  exit /b 1
)

echo.
echo ============================================================
echo   PUSH CALLPREFIXBLOCKER LEN GITHUB
echo   Tai khoan: %GITHUB_USER%
echo ============================================================
echo.

cd /d "%REPO_DIR%"

REM --- 1. Xoa remote cu neu co (de chay lai nhieu lan duoc) ---
git remote remove origin 2>nul

REM --- 2. Them remote moi ---
git remote add origin https://github.com/%GITHUB_USER%/CallPrefixBlocker.git

REM --- 3. Chuan bi commit ---
git add -A
git -c user.name="CallPrefixBlocker User" -c user.email="user@local" commit -m "Build iPhone IPA via GitHub Actions"

REM --- 4. Push ---
echo.
echo [DANG PUSH] Ban co the duoc yeu cau nhap mat khau / Personal Access Token.
echo   - GitHub khong chap nhan mat khau tai khoan cho HTTPS push.
echo   - Neu hoi "Username": nhap ten tai khoan GitHub cua ban.
echo   - Neu hoi "Password": dan MOT Personal Access Token (khong phai mat khau).
echo.
echo.

git push -u origin main

if %ERRORLEVEL% NEQ 0 (
  echo.
  echo ============================================================
  echo   PUSH THAT BAI.  Hay lam theo huong dan duoi day:
  echo ============================================================
  echo.
  echo   1. Tao Personal Access Token tren GitHub:
  echo      Settings ^> Developer settings ^> Personal access tokens ^> Tokens (classic)
  echo      - Tick:  repo        (bat buoc)
  echo      - Tick:  repo        (bat buoc)
  echo      - Thoi han: 30 ngay hoac 90 ngay
  echo      - Copy token da sinh
  echo.
  echo   2. Chay lai script nay, va khi GitHub hoi Password:
  echo      - Username: ten tai khoan GitHub cua ban
  echo      - Password: DAN TOKEN do (khong phai mat khau tai khoan)
  echo.
  echo   3. Hoac dung cach push bang SSH:
  echo      git remote add origin git@github.com:%GITHUB_USER%/CallPrefixBlocker.git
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
echo   1. Mo trang GitHub:  https://github.com/%GITHUB_USER%/CallPrefixBlocker/actions
echo   2. Cho workflow "Build iPhone IPA" chay xong (~3 phut).
echo   3. Cuon xuong phan Artifacts, tai file CallPrefixBlocker-IPA.zip
echo   4. Giai nen ra, lay file CallPrefixBlocker-FreeAppleID.ipa
echo   5. Cai len iPhone bang Sideloadly (xem HUONG-DAN-CAI-DAT.md)
echo.
pause
