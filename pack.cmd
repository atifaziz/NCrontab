@echo off
setlocal
pushd "%~dp0" || exit /b 1
dotnet tool restore && dotnet pwsh -NoProfile -File build.ps1 -Pack %*
set EXIT_CODE=%ERRORLEVEL%
popd
exit /b %EXIT_CODE%
