; TowerObj.asm
; CSE 3120 Contest 1
; Ioannis Limniatis, Nick Bleeker

Include masmTD.inc

; findTarget PROTO Not written yet, will be added to BalloonObj will find the closest balloon in range
; damageBalloon PROTO
; EXTERNDEF tempMoney:DWORD

maxTowers = 10 ;current max towers, can be changed
towerCost = 50 ;cost needed to place a tower, can be changed
towerRange = 4 ;How far the tower sees, can be changed
towerFireRate = 23 ; How fast the tower fires, can be changed
towerDamage = 1 ; How much damage the tower does, can be changed

towerVisual = ((magenta SHL 4) OR white) OR ('/' SHL 8) OR ('\' SHL 16)
sniperVisual = ((lightCyan SHL 4) OR black) OR ('-' SHL 8) OR ('+' SHL 16)
cannonVisual = ((brown SHL 4) OR white) OR ('=' SHL 8) OR ('O' SHL 16)

normalShot = 0 ;Normal tower
Sniper = 1 ; Sniper Tower
CamoShot = 2
Cannon = 2
LeadShot = 1

.data

towerX BYTE maxTowers DUP(0)
towerY BYTE maxTowers DUP(0)
towerTicksPerFrame BYTE maxTowers DUP(0)
towerType BYTE maxTowers DUP(0)
currTower BYTE normalShot
towerCount DWORD 0

towerCosts DWORD towerCost, 150, 100
towerRefund DWORD towerCost * 7/10, 150 * 7/10, 100 * 7/10
towerCustomRange BYTE towerRange, 60, 3
towerTicks BYTE towerFireRate, 40, 25
towerDamageRange BYTE towerDamage, 3, 2
balloonSight BYTE 0, CamoShot, LeadShot
towerLooks DWORD towerVisual, sniperVisual, cannonVisual

.code

;Places a tower under the cursor if it is a valid spot to place a tower, checks if there is money to place

placeTower PROC

	push eax
	push ebx
	push ecx
	push edx

	mov eax, towerCount
	cmp eax, maxTowers

	jae placeDone

	movzx edx, currTower
	mov eax, tempMoney
	cmp eax, towerCosts[edx*4]

	jb placeDone

	mov ebx, cursorY
	imul ebx, MAP_W
	add ebx, cursorX

	cmp mapGrid[ebx], T_GRASS
	jne placeDone

	mov mapGrid[ebx], T_TOWER

	mov eax, towerLooks[edx*4]
	mov baseLook[ebx*4], eax
	mov eax, towerCosts[edx*4]
	sub tempMoney, eax
	mov hudTemp, 1

	mov ecx, towerCount
	mov eax, cursorX
	mov towerX[ecx], al
	mov eax, cursorY
	mov towerY[ecx], al
	mov towerTicksPerFrame[ecx], 0
	mov towerType[ecx], dl
	inc towerCount

placeDone:

	pop edx
	pop ecx
	pop ebx
	pop eax
	ret

placeTower ENDP

towerTick PROC

	push eax
	push ebx
	push ecx
	push edx
	push esi
	push edi

	mov ecx, towerCount
	cmp ecx, 0
	je towerTickDone

	mov esi, 0

towerLoop:

	cmp towerTicksPerFrame[esi], 0
	je towerReadyShoot

	dec towerTicksPerFrame[esi]
	jmp towerNext

towerReadyShoot:

	mov dl, towerX[esi]
	mov dh, towerY[esi]
	
	movzx edi, towerType[esi]
	mov bl, towerCustomRange[edi]
	mov bh, balloonSight[edi]

	call findTarget
	cmp eax, -1

	je towerNext

	mov bl, towerDamageRange[edi]
	call damageBalloon
	mov al, towerTicks[edi]
	mov towerTicksPerFrame[esi], al

towerNext:

	inc esi
	loop towerLoop

towerTickDone:

	pop edi
	pop esi
	pop edx
	pop ecx
	pop ebx
	pop eax
	ret

towerTick ENDP

sellTower PROC USES eax ebx ecx edx
; sells the tower under the cursor for 70% of original cost
	mov ecx, towerCount
	xor edx, edx				; tower index
sellFind:
	cmp edx, ecx
	jae sellDone				; no tower on tile
	movzx eax, towerX[edx]
	cmp eax, cursorX
	jne sellNext
	movzx eax, towerY[edx]
	cmp eax, cursorY
	je sellFound
sellNext:
	inc edx
	jmp sellFind
sellFound:

	movzx eax, towerType[edx]
	mov eax, towerRefund[eax*4]
	add tempMoney, eax

	dec ecx						; ecx = index of last tower
	mov towerCount, ecx
	mov al, towerX[ecx]			; moves the last tower into this slot
	mov towerX[edx], al
	mov al, towerY[ecx]
	mov towerY[edx], al
	mov al, towerTicksPerFrame[ecx]
	mov towerTicksPerFrame[edx], al

	mov al, towerType[ecx]
	mov towerType[edx], al

	; tuens the tile back to grass
	mov ebx, cursorY
	imul ebx, MAP_W
	add ebx, cursorX
	mov mapGrid[ebx], T_GRASS
	mov baseLook[ebx*4], LOOK_GRASS

	mov hudTemp, 1

sellDone:
	ret
sellTower ENDP

ResetTowers PROC
	mov towerCount, 0
	mov currTower, normalShot
	ret
ResetTowers ENDP
END