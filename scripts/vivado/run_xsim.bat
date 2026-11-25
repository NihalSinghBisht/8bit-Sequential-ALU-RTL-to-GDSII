@echo off
REM Vivado simulator on Windows. Run from a "Vivado Tcl Shell" or a cmd window
REM where Vivado's settings64.bat has been called.
REM Usage: scripts\vivado\run_xsim.bat [tb_alu_top|tb_alu_addsub|tb_alu_shifter|tb_alu_muldiv]
set TB=%1
if "%TB%"=="" set TB=tb_alu_top
set TBDIR=unit
if "%TB%"=="tb_alu_top" set TBDIR=integration
cd /d "%~dp0\..\.."
if not exist build\xsim mkdir build\xsim
cd build\xsim
set R=..\..\rtl
call xvlog -i %R%\include %R%\datapath\alu_addsub.v %R%\datapath\alu_logic.v %R%\datapath\alu_shifter.v %R%\datapath\alu_muldiv.v %R%\flags\alu_flags.v %R%\control\alu_control.v %R%\datapath\alu_datapath.v %R%\top\alu_top.v ..\..\tb\%TBDIR%\%TB%.v || exit /b 1
call xelab -debug typical %TB% -s %TB%_snap || exit /b 1
call xsim %TB%_snap -R
