; main.asm
; CSE3120 Contest 1
; Nicholas Bleeker

INCLUDE masmTD.inc

.data
frameStart DWORD 0
;tickCount DWORD 0  temporary for testing
lives SDWORD START_LIVES
gameState DWORD STATE_PLAYING

.code
main PROC
    call Randomize          ; random number for flower placement
    call InitConsole
    call InitMap            ; fills map with grass and flowers
    call BalloonInit
    call WaveInit           ; initializes wave data
    call InvalidateScreen   ; clears screen and forces a first draw
gameLoop:
    call GetMseconds        ; eax = milliseconds since midnight
    mov frameStart, eax

    call CheckConsoleSize   ; eax = 1 if the window is the correct size
    test eax, eax
    jnz sizeOK
    call PollQuitKey        ; Game paused
    cmp eax, 1
    je quit
    jmp waitTick

sizeOK:
    cmp gameState, STATE_PLAYING
    jne endScreen

    call HandleInput                ; eax = 1 if esc was pressed
    cmp eax, 1
    je quit
    call balloonTick
    call towerTick
    call RenderFrame

    cmp lives, 0
    jg checkWon
    mov gameState, STATE_LOST
    jmp enterEND
checkWon:
    cmp gameState, STATE_WON
    jne waitTick
enterEND:
    mov hudTemp, 1
    jmp waitTick

endScreen:
    cmp hudTemp, 0
    je endKeys
    mov eax, gameState
    call DrawEndScreen
    mov hudTemp, 0

endKeys:
    call PollEndKey
    cmp eax, 1
    je quit
    cmp eax, 2
    jne waitTick
    call ResetGame

waitTick:
    call GetMseconds
    sub eax, frameStart ; eax = ms of the frame
    cmp eax, TICK_MS    ; unsigned and catches midnight wrap
    jae gameLoop        ; if late, immediately starts the next frame
    mov ebx, TICK_MS
    sub ebx, eax
    mov eax, ebx
    call Delay
    jmp gameLoop

quit:
    mov eax, (black SHL 4) OR lightGray ; Returns terminal to normal colors
    call SetTextColor
    call Clrscr                         ; clears terminal
    exit                     

main ENDP

ResetGame PROC
    mov lives, START_LIVES
    mov tempMoney, START_MONEY
    call InitMap                    ; resets map
    call BalloonInit                ; empties balloon array
    call ResetTowers                ; tower count = 0
    call WaveInit                   ; resets wave data
    mov gameState, STATE_PLAYING
    call InvalidateScreen
    ret
ResetGame ENDP
END main
