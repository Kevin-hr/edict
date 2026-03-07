@echo off
echo ========================================
echo   Edict Dashboard Launcher
echo ========================================
echo.
echo Starting Edict dashboard on http://localhost:7891
echo.
wsl -d Ubuntu -u edict -e bash -c "cd ~/edict && python3 dashboard/server.py"
