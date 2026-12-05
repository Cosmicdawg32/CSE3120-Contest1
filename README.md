# MASM TD
**1st place, CSE3120 Game Contest, Florida Tech**

A Bloons TD style tower defense game written in x86 assembly (MASM). It runs in the Windows console.

<p align="center"><img src="debugStuff/MASMTDgif.gif" alt="MASM TD gameplay" width="700"></p>

For the CSE3120 class game contest, our team made a Bloons TD clone. Balloons travel along a path and you place towers to pop them before they get to the end. The game won 1st place out of 19 teams in the class competition.

## Technical Highlights
- **Fixed tickrate of 25 ticks per second**
    - Each frame is timed with `GetMseconds`. The loop sleeps for only the time left in the tick and handles the midnight wraparound of the millisecond timer.
- **Dirty flag rendering**
    - A screen cache holds the last thing drawn on each tile of the map with only tiles that are changed being redrawn. This prevents the console from flickering.
- **Balloon object pool**
    - The balloons are held in an array of `Balloon` structs that get reused.
- **Data driven waves**
    - Each wave is a list of `WaveGroup` structs that a state machine reads.
- **Modular build**
    - The game is split across 5 source files and a shared include file.


## Building and Running
**Requirements:** Windows, Visual Studio with the C++ workload, and the Irvine32 library.

1. Ensure that the src folder and build.bat are located in the same directory
2. Open build.bat in Notepad or an IDE
3. On line 19, change `C:\Irvine` to where IRVINE32.inc is located on your machine
4. Save changes and run build.bat
5. Run masmTD.exe and resize the console window to the correct size
6. Have fun!

## Team
- **Nicholas Bleeker** ([@Cosmicdawg32](https://github.com/Cosmicdawg32)): Game loop, map, rendering and UI, wave system, HUD, game states, build script
- **Ioannis Limniatis** ([@JohnArmageddon](https://github.com/JohnArmageddon)): Towers, balloon types (camo & lead), targeting

Sources used are listed in [SOURCES.md](SOURCES.md).
