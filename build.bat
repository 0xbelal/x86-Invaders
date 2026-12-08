@echo off
rem Builds build\invaders.com from src\invaders.asm (data.asm and lib.asm are included by it).
rem TASM.EXE and TLINK.EXE must be in tools\ or on the PATH.
cd src
path ..\tools;%path%
tasm invaders.asm, ..\build\invaders.obj
if errorlevel 1 goto done
tlink /t ..\build\invaders.obj, ..\build\invaders.com
:done
cd ..
