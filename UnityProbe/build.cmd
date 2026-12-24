@echo off
setlocal
cd /d "%~dp0"
set "EDITOR=%ProgramFiles%\Unity\Hub\Editor\6000.3.12f1\Editor\Unity.exe"
if not exist "%EDITOR%" (
  echo Install Unity 6000.3.12f1 with Android Build Support, SDK, NDK and OpenJDK.
  exit /b 1
)
"%EDITOR%" -batchmode -nographics -quit -projectPath "%CD%" -buildTarget Android -executeMethod ProbeBuild.Android -logFile "%CD%\Logs-Android.txt"
if errorlevel 1 exit /b 1
if not exist Build\Eirdan-Unity-Test.apk exit /b 1
echo Built Build\Eirdan-Unity-Test.apk
