@echo off
echo ========================================
echo   Edict WSL Setup - Step 1: Install
echo ========================================
echo.
echo This script will:
echo   1. Enter WSL as 'edict' user
echo   2. Install OpenClaw globally
echo   3. Run the Edict install.sh script
echo.
echo IMPORTANT: After running this, you need to manually run:
echo   openclaw init
echo.
echo Press any key to continue...
pause > nul

wsl -d Ubuntu -u edict -e bash -c "npm install -g openclaw && cd ~/edict && ./install.sh"

echo.
echo ========================================
echo Installation complete!
echo ========================================
echo.
echo NEXT STEPS:
echo   1. Run: openclaw init
echo      - Select 'minimax' as provider
echo      - Enter your MiniMax API key
echo   2. Then run: python3 dashboard/server.py
echo.
pause
