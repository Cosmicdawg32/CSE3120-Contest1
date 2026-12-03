; BalloonOBJ.asm
; CSE3120 Contest 1
; Ioannis Limniatis, Nicholas Bleeker

; Usage of STRUCT was utilized from https://learn.microsoft.com/en-us/cpp/assembler/masm/struct-masm?view=msvc-170
; Usage of call was utilized from https://www.coddykit.com/courses/assembly/defining-and-calling-procedures-2278939
; Usage of .IF and .ELSE utilized from https://learn.microsoft.com/en-us/cpp/assembler/masm/if-masm?view=msvc-170
; USage of OR from https://www.tutorialspoint.com/assembly_programming/assembly_logical_instructions.htm

; BalloonsArr utilized from https://gameprogrammingpatterns.com/object-pool.html

INCLUDE masmTD.inc
;DrawLook PROTO
;EXTERNDEF tempMoney:DWORD


maxBalloonCount = 100
balloonRed = 1
balloonYellow = 2
balloonBlue = 3
balloonGreen = 4
typeLead = 1
typeCamo = 2
leadSpeed = 8

Balloon STRUCT

	active BYTE ?
	balloonType BYTE ?
	hp BYTE ?
	moveTick BYTE ?
	balloonPathing DWORD ?

Balloon ENDS

.data
targetX BYTE 0
targetY BYTE 0
targetRange BYTE 0
targetSpecific BYTE 0 ;Check if the tower can hit a specified balloon, such as lead or camo

balloonSpeed BYTE 0, 6, 5, 4, 3 ;Tickspeed setup, subject to change through testing goes in the order red yellow blue green
balloonHealth BYTE 1, 2, 3, 4 ; Health setup, subject to change through testing follows the order of red yellow blue greeen

BalloonsArr Balloon maxBalloonCount DUP (<>)
tempPath Byte 200 * 2 DUP(0) ;Temporary until map is done
tempPathLen DWORD 200 ;Temporary until map is done
tempMoney DWORD START_MONEY; Temporary until maps and towers are closer to completion

balloonLooks DWORD 0

	DWORD ((red SHL 4) OR white) OR  ('(' SHL 8) OR ( ')' SHL 16) ;red
	DWORD ((yellow SHL 4) OR black) OR  ('(' SHL 8) OR ( ')' SHL 16) ;yellow
	DWORD ((blue SHL 4) OR white) OR  ('(' SHL 8) OR ( ')' SHL 16) ;blue
	DWORD ((green SHL 4) OR white) OR  ('(' SHL 8) OR ( ')' SHL 16) ;green

leadLook DWORD ((black SHL 4) OR white) OR ('(' SHL 8) OR (')' SHL 16) ;black
camoLook DWORD ((gray SHL 4) OR white) OR ('(' SHL 8) OR (')' SHL 16) ;gray 

WaveGroup STRUCT
	wgCount BYTE ?	; balloonsin the wave
	wgHP BYTE ?		; balloonRed, balloonGreen, etc
	wgType BYTE ?	; 0, typeLead, typeCamo
	wgGap BYTE ?	; ticks between spawns (25 = 1 second)
WaveGroup ENDS

END_OF_WAVE = 0		; wgCount value that ends the wave
END_OF_GAME = 0FFh	; wgCount value after the last wave

WAVE_BREAK = 0
WAVE_SPAWNING = 1
WAVE_CLEARNING = 2

BREAK_TICKS = 125	; 5 second between waves

waveState DWORD WAVE_BREAK
waveNum DWORD 0					; 0 if before wave 1
waveTimer DWORD Break_TICKS		; break timer/ spawn gap
groupPtr DWORD 0				; address of the current WaveGroup
groupLeft DWORD 0				; balloons left in the current WaveGroup

waveData LABEL BYTE
; wave 1
	WaveGroup <6, balloonRed, 0, 25>
	WaveGroup <END_OF_WAVE, 0, 0, 0>
; wave 2
	WaveGroup <10, balloonRed, 0, 15>
	WaveGroup <4, balloonYellow, 0, 25>
	WaveGroup <END_OF_WAVE, 0, 0, 0>
; wave 3
	WaveGroup <12, balloonYellow, 0, 15>
	WaveGroup <5, balloonBlue, 0, 25>
	WaveGroup <END_OF_WAVE, 0, 0, 0>
; wave 4 - camo balloon
	WaveGroup <12, balloonRed, 0, 8>
	WaveGroup <3, balloonYellow, typeCamo, 30>
	WaveGroup <6, balloonBlue, 0, 20>
	WaveGroup <END_OF_WAVE, 0, 0, 0>
; wave 5 - lead balloon
	WaveGroup <8, balloonBlue, 0, 15>
	WaveGroup <3, balloonBlue, typeLead, 40>
	WaveGroup <6, balloonGreen, 0, 25>
	WaveGroup <END_OF_WAVE, 0, 0, 0>
; wave 6
	WaveGroup <10, balloonGreen, 0, 12>
	WaveGroup <4, balloonBlue, typeCamo, 25>
	WaveGroup <4, balloonGreen, typeLead, 30>
	WaveGroup <END_OF_WAVE, 0, 0, 0>

	WaveGroup <END_OF_GAME, 0, 0, 0>

IF DEBUG_HUD
.data
dbgLives BYTE "DEBUG Lives: ", 0
dbgMoney BYTE "DEBUG Money: ", 0
dbgActive BYTE "DEBUG Active Balloons: ", 0
dbgPad BYTE "          ", 0
dbgWave BYTE "DEBUG Wave: ", 0
dbgState BYTE "DEBUG State: ", 0
dbgTimer BYTE "DEBUG Timer: ", 0
dbgLeft BYTE "DEBUG Left: ", 0
.code

DbgField PROC
; edx = label, eax = value
	call WriteString
	call WriteDec
	ret
DbgField ENDP

DrawDebug PROC USES eax edx
	mov dh, HUD_ROWS+2
	mov dl, 0
	call Gotoxy
	mov eax, (black SHL 4) OR lightCyan
	call SetTextColor

	mov edx, OFFSET dbgLives
	mov eax, lives
	call DbgField
	mov edx, OFFSET dbgMoney
	mov eax, tempMoney
	call DbgField
	mov edx, OFFSET dbgActive
	call CountBalloons
	call DbgField
	
	mov edx, OFFSET dbgWave
	mov eax, waveNum
	call DbgField
	mov edx, OFFSET dbgState
	mov eax, waveState
	call DbgField
	mov edx, OFFSET dbgTimer
	mov eax, waveTimer
	call DbgField
	mov edx, OFFSET dbgLeft
	mov eax, groupLeft
	call DbgField

	mov edx, OFFSET dbgPad
	call WriteString
	ret
DrawDebug ENDP
ENDIF

.code

WaveInit PROC
	mov waveState, WAVE_BREAK
	mov waveTimer, BREAK_TICKS
	mov waveNum, 0
	mov groupPtr, OFFSET waveData
	mov groupLeft, 0
	ret
WaveInit ENDP

;Retrieve the index of the balloon and turn it into an address for the struct

balloonPointer PROC

	push eax
	mov esi, OFFSET BalloonsArr
	imul eax, SIZEOF Balloon

	add esi, eax
	pop eax
	ret

balloonPointer ENDP

; Clear the balloon slot on startup and restart, so games can start with no balloons on the map

BalloonInit PROC
	
	push ecx
	push esi
	mov esi, OFFSET BalloonsArr
	mov ecx, maxBalloonCount * SIZEOF Balloon

ClearLoop:

	mov BYTE PTR [esi], 0
	inc esi
	loop ClearLoop
	pop esi
	pop ecx
	ret

BalloonInit ENDP

;Places balloon at the start of the path

SpawnBalloon PROC

	push ebx
	push ecx
	push edx
	push esi

	movzx edx, al
	mov esi, OFFSET BalloonsArr
	mov ebx, 0
	mov ecx, maxBalloonCount

spawnLoopSearch:

	cmp		(Balloon PTR [esi]).active,0
	je		spawnLoopFound
	add		esi, SIZEOF Balloon
	inc		ebx
	loop	spawnLoopSearch
	;If every slot is full
	mov		eax, -1
	jmp		spawnloopEnd

spawnLoopFound:

	mov (Balloon PTR [esi]).active,1
	mov (Balloon PTR [esi]).hp,dl
	mov (Balloon PTR [esi]).balloonType,ah
	mov (Balloon PTR [esi]).moveTick,0
	mov (Balloon PTR [esi]).balloonPathing,0
	mov eax, ebx

spawnloopEND:

	pop esi
	pop edx
	pop ecx
	pop ebx
	ret

SpawnBalloon ENDP

;Runs when a balloon is popped so it can be removed from the map

popBalloon PROC

push esi
call balloonPointer

mov (Balloon PTR [esi]).active,0
pop esi
ret

popBalloon ENDP

;Finds the current map tile a balloon could be on for computation

findBalloon PROC

	push ebx
	push esi
	call balloonPointer
	mov ebx,(Balloon PTR [esi]).balloonPathing
	mov dl,pathTiles[ebx*2]
	mov dh,pathTiles[ebx*2+1]
	pop esi
	pop ebx
	ret

findBalloon ENDP

;Moves the balloon each tick according to the balloons speed.

moveBalloon PROC

	push eax
	push ebx
	push ecx
	push edx
	push esi

	mov esi, OFFSET BalloonsArr
	mov ebx, 0
	mov ecx, maxBalloonCount

	moveLoop:

	cmp (Balloon PTR [esi]).active,0
	je moveNextBalloon

	inc (Balloon PTR [esi]).moveTick

	movzx eax,(Balloon PTR [esi]).hp
	mov dl,balloonSpeed[eax]

	cmp (Balloon PTR [esi]).balloonType, typeLead
	jne moveSpeedReady
	mov dl, leadSpeed
	
	moveSpeedReady:

	cmp (Balloon PTR [esi]).moveTick,dl
	jb	moveNextBalloon

	mov (Balloon PTR [esi]).moveTick,0
	inc (Balloon PTR [esi]).balloonPathing
	mov eax, (Balloon PTR [esi]).balloonPathing 
	cmp eax, pathLen

	jb moveNextBalloon
	
	movzx eax, (Balloon PTR [esi]).hp	; lives lost = layers left
	sub lives, eax
	cmp lives, 0
	jge @f
	mov lives, 0
@@: mov hudTemp, 1
	mov eax, ebx
	call popBalloon

	moveNextBalloon:

	add esi, SIZEOF Balloon
	inc ebx
	loop moveLoop

	pop esi
	pop edx
	pop ecx
	pop ebx
	pop eax

	ret

moveBalloon ENDP

;Computates the damage given to the balloon, decreaasing layers until there are non left and the balloon has to pop

damageBalloon PROC

	push edx
	push ebx
	push esi

	call balloonPointer

	mov dl, (Balloon PTR [esi]).hp

	.IF dl <= bl				; hit pops the balloon

		movzx ebx, dl			
		add tempMoney, ebx		; $1 per layer popped
		add tempMoney, POP_BONUS		; bonus for fully popping the balloon
		call popBalloon

	.ELSE

		sub (Balloon PTR [esi]).hp,bl
		movzx ebx, bl
		add tempMoney, ebx

	.ENDIF

	mov hudTemp, 1		; redraws the hud to update the money count
	pop esi
	pop ebx
	pop edx
	ret

damageBalloon ENDP

;Will run every game tick, spawns a new balloon every set amount set in spawnTicks, and moves all balloons on the map foward

balloonTick PROC USES eax esi
	mov esi, groupPtr
	cmp waveState, WAVE_BREAK
	je tickBreak
	cmp waveState, WAVE_SPAWNING
	je tickSpawn
	jmp tickClearing

tickBreak:
; waiting between waves
	dec waveTimer
	jnz tickMove
	inc waveNum
	mov hudTemp, 1
	mov waveState, WAVE_SPAWNING
	movzx eax, (WaveGroup PTR [esi]).wgCount
	mov groupLeft, eax
	mov waveTimer, 0				; first balloon spawns immediately
	jmp tickMove

tickSpawn:
; spawns current wave group
	cmp waveTimer, 0
	je spawnNow
	dec waveTimer
	jmp tickMove					; if the pool is full, it retries the next tick
spawnNow:
	mov al, (WaveGroup PTR [esi]).wgHP
	mov ah, (WaveGroup PTR [esi]).wgType
	call SpawnBalloon
	cmp eax, -1
	je tickMove
	movzx eax, (WaveGroup PTR [esi]).wgGap
	mov waveTimer, eax
	dec groupLeft
	jnz tickMove
	add esi, SIZEOF WaveGroup		; once the group is done, steps to the next group
	mov groupPtr, esi
	movzx eax, (WaveGroup PTR [esi]).wgCount
	cmp eax, END_OF_WAVE
	je allSpawned
	mov groupLeft, eax
	jmp tickMove
allSpawned:
	mov waveState, WAVE_CLEARNING
	jmp tickMove

tickClearing:
; waiting for all balloons to be popped before starting the next wave
	call CountBalloons
	test eax, eax
	jnz tickMove
	add tempMoney, WAVE_BONUS
	mov hudTemp, 1
	add esi, SIZEOF WaveGroup		; steps past the END_OF_WAVE marker
	mov groupPtr, esi
	cmp (WaveGroup PTR [esi]).wgCount, END_OF_GAME
	je allWavesDone
	mov waveState, WAVE_BREAK
	mov waveTimer, BREAK_TICKS
	jmp tickMove
allWavesDone:
	mov gameState, STATE_WON		; end of game

tickMove:
	call moveBalloon
	ret
balloonTick ENDP

;Draws every active balloon the map, for note it will be called after RenderFrame, resuses and utilies moveBalloon code

drawBalloons PROC

	push eax
	push ebx
	push ecx
	push edx
	push esi
	push edi

	mov esi, OFFSET BalloonsArr
	xor ebx, ebx					; balloon index
	mov ecx, maxBalloonCount

drawLoop:

	cmp (Balloon PTR [esi]).active,0
	je drawNextBalloon

	mov eax, ebx
	call findBalloon		

	movzx edi, dh
	imul edi, MAP_W
	movzx eax, dl
	add edi, eax

	cmp (Balloon PTR [esi]).balloonType, typeLead
	jne drawCheckCamo
	mov eax, leadLook
	jmp drawStore

drawCheckCamo:

	cmp (Balloon PTR [esi]).balloonType, typeCamo
	jne drawNormal
	mov eax, camoLook ;camo is always gray
	jmp drawStore

drawNormal:

	movzx eax, (Balloon PTR [esi]).hp
	mov eax, balloonLooks[eax*4]

drawStore:

	mov overlay[edi*4], eax

drawNextBalloon:
	
	add esi, SIZEOF Balloon
	inc ebx
	loop drawLoop

	pop edi
	pop esi
	pop edx
	pop ecx
	pop ebx
	pop eax
	ret
drawBalloons ENDP

findTarget PROC

	push ebx
	push ecx
	push edx
	push esi
	push edi

	mov targetX, dl
	mov targetY, dh
	mov targetRange, bl

	mov targetSpecific, bh

	mov esi, OFFSET BalloonsArr
	mov ebx, 0
	mov ecx, maxBalloonCount

targetLoop:

	cmp (Balloon PTR [esi]).active,0

	je targetNext

	cmp (Balloon PTR [esi]).balloonType, typeLead
	jne targetCheckCamo
	cmp targetSpecific, typeLead
	jne targetNext

targetCheckCamo:

	cmp (Balloon PTR [esi]).balloonType, typeCamo
	jne targetCheckRange
	cmp targetSpecific, typeCamo
	jne targetNext

targetCheckRange:

	mov eax, ebx
	call findBalloon

	movzx eax, dl
	movzx edi, targetX
	sub eax, edi
	jns targetXPositive
	neg eax

targetXPositive:

	movzx edi, targetRange
	cmp eax, edi
	ja targetNext

	movzx eax, dh
	movzx edi, targetY
	sub eax, edi

	jns targetYPositive
	neg eax

targetYPositive:

	movzx edi, targetRange
	cmp eax, edi
	ja targetNext

	mov eax, ebx
	jmp targetDone

targetNext:

	add esi, SIZEOF Balloon
	inc ebx
	loop targetLoop

	mov eax, -1

targetDone:

	pop edi
	pop esi
	pop edx
	pop ecx
	pop ebx
	ret

findTarget ENDP

countBalloons PROC USES ecx esi
; returns eax = number of active balloons on the map
	xor eax, eax
	mov esi, OFFSET BalloonsArr
	mov ecx, maxBalloonCount
L1:
	cmp (Balloon PTR [esi]).active, 0
	je L2
	inc eax
L2:
	add esi, SIZEOF Balloon
	loop L1
	ret
countBalloons ENDP

balloonsLeft PROC USES edx esi
; returns eax = number of balloons still to spawn + balloons on the map
	call countBalloons
	cmp waveState, WAVE_SPAWNING
	jne Done
	add eax, groupLeft
	mov esi, groupPtr
Next:
	add esi, SIZEOF WaveGroup
	cmp (WaveGroup PTR [esi]).wgCount, END_OF_WAVE
	je DONE
	movzx edx, (WaveGroup PTR [esi]).wgCount
	add eax, edx
	jmp Next
Done:
	ret
balloonsLeft ENDP

END