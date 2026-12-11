@echo off
rem DEBUG ONLY (not for merge): stands in for ruby -S rspec in the Windows group step.
echo fake rspec %*
echo %* | findstr /C:"spec/lib/webui --format" >nul && (
  echo webui group: hanging
  powershell -NoProfile -Command "Start-Sleep 600"
  exit /b 0
)
echo %* | findstr /C:"script_scope_builder_spec.rb" >nul && (
  echo builder group: failing
  exit /b 1
)
exit /b 0
