; SINNHALTIG / PIXEL BREAKOUT
; Das Spiel laeuft komplett auf dem 6510. Nur der kleine SYS-Aufruf
; im BASIC-Header startet den Maschinencode beim Laden des PRG.

SCREEN          = $0400
COLOR_RAM       = $d800
VIC             = $d000
JOY_PORT_2      = $dc00
TILE            = $60
TILE_ORANGE     = $6a
BALL_CELL_SCALE = 4
; X=18 liegt mittig unter der Wortmarke im freien Spielbereich.
START_BALL_X    = 18*BALL_CELL_SCALE
START_BALL_Y    = 20*BALL_CELL_SCALE
START_PADDLE_X  = 20*BALL_CELL_SCALE
BALL_DATA       = $0340
PADDLE_DATA     = $0380

; Die zwei indirekten Zeiger liegen im Zero Page. IRQs bleiben aus,
; damit weder KERNAL-Routinen noch BASIC diese Arbeitsbytes veraendern.
SCREEN_PTR      = $fb
COLOR_PTR       = $fd
LOGO_PTR        = $f7

; Ein C64 startet ein PRG bei $0801 als BASIC-Programm. Diese eine
; BASIC-Zeile ruft den direkt dahinterliegenden 6502-Code mit SYS auf.
* = $0801
    .word BasicEnd
    .word 10
    .byte $9e
    .text "2061"
    .byte 0
BasicEnd:
    .word 0

* = $080d

Start:
    sei
    cld
    jsr CopyCharacterSet
    jsr CopySpriteData
    jsr SetupVideo

; Dieser Einstieg wird auch nach FIRE am Ende einer Runde benutzt.
NewGame:
    ldx #$ff
    txs
    jsr SetupSound
    jsr ClearScreen
; $07F8/$07F9 sind die Sprite-Pointer im aktiven VIC-Bildschirm.
    lda #13
    sta $07f8
    lda #14
    sta $07f9

    lda #0
    sta ScoreThousands
    sta ScoreHundreds
    sta ScoreTens
    lda #1
    sta LevelNumber
    sta LevelSpeed
    lda #3
    sta Lives
    ; Der Ball startet unter den Reihen und steigt zunaechst senkrecht auf.
    lda #START_BALL_X
    sta BallX
    lda #START_BALL_Y
    sta BallY
    lda #START_PADDLE_X
    sta PaddleX
    lda #0
    sta BallDX
    sta MotionToggle
    sta AngleRate
    lda #$ff
    sta BallDY
    lda #94
    sta BricksLow
    lda #0
    sta BricksHigh

    jsr DrawHeader
    jsr DrawBrickRows
    jsr DrawHUD
    jsr DrawPrompt
    jsr DrawTagline
    jsr UpdateSprites

WaitForStart:
    jsr WaitFrame
    jsr TickSound
    lda JOY_PORT_2
    and #$10
    bne WaitForStart
    jsr ClearPrompt

; Pro Level kommen weitere 2-Pixel-Substeps pro PAL-Frame dazu.
GameLoop:
    jsr WaitFrame
    jsr ReadJoystick
    jsr TickSound
    lda LevelSpeed
    sta StepsRemaining
StepBallLoop:
    jsr StepBall
    dec StepsRemaining
    bne StepBallLoop
    jsr UpdateSprites
    jmp GameLoop

; ------------------------------------------------------------
; Opstart: RAM-charset, VIC-II, scherm en sprites
; ------------------------------------------------------------

CopyCharacterSet:
; $01 ist der 6510-Speicherport; Bit 2 blendet das Zeichensatz-ROM ein.
    lda $01
    sta SavedMemoryPort
    and #$fb
    sta $01

; Vier 256-byte Seiten kopieren die C64-Standardzeichen aus $D000.
; Der VIC-II kann ROM nicht direkt aus dem gewaehlten RAM-Bereich lesen.
    ldx #0
CopyFontLoop:
    lda $d000,x
    sta $3000,x
    lda $d100,x
    sta $3100,x
    lda $d200,x
    sta $3200,x
    lda $d300,x
    sta $3300,x
    inx
    bne CopyFontLoop

    lda SavedMemoryPort
    sta $01

; Codes 96-106 enthalten multicolor Ziegel und die mehrfarbige Wortmarke.
    ldx #0
CopyBrandGlyphs:
    lda BrandGlyphs,x
    sta $3300,x
    inx
    cpx #88
    bne CopyBrandGlyphs
    rts

CopySpriteData:
    ldx #0
CopySpritesLoop:
    lda BallSprite,x
    sta BALL_DATA,x
    lda PaddleSprite,x
    sta PADDLE_DATA,x
    inx
    cpx #64
    bne CopySpritesLoop
    rts

SetupSound:
; SID $D400/$D401: Frequenz Stimme 1; $D404: Wellenform/Gate.
; SID $D405/$D406: Attack/Decay und Sustain/Release; $D418: Lautstaerke.
    lda #0
    sta $d404 ; Gate Stimme 1 aus
    sta SoundFrames
    lda #$08
    sta $d405 ; Attack 0, Decay 8
    lda #$f2
    sta $d406 ; Sustain 15, Release 2
    lda #$0f
    sta $d418 ; Master volume 15
    rts

SetupVideo:
; CIA2 $DD00 waehlt VIC-Bank 0; VIC $D018 setzt Bildschirm $0400/Charset $3000.
    lda $dd00
    ora #$03
    sta $dd00
    lda #$1c
    sta $d018 ; VIC: Bildschirm- und Zeichensatzbasis
    lda #$18
    sta $d016 ; VIC: 40 Spalten plus Multicolor-Zeichenmodus
    lda #8
    sta $d022 ; VIC: gemeinsame Multicolor-Farbe 1, Orange
    lda #11
    sta $d023 ; VIC: gemeinsame Multicolor-Farbe 2, dunkles Anthrazit
    lda #1
    sta $d020 ; VIC: Rahmenfarbe
    sta $d021 ; VIC: Hintergrundfarbe
    sta $d015 ; VIC: Sprite 0 aktiv
    sta $d010 ; VIC: X-High-Bit von Sprite 0
    lda #6
    sta $d027 ; VIC: Sprite-0-Farbe
    lda #2
    sta $d01c ; VIC: Sprite 1 im Multicolor-Modus
    lda #8
    sta $d025 ; VIC: gemeinsame Sprite-Multicolor-Farbe 0, Orange
    lda #11
    sta $d026 ; VIC: gemeinsame Sprite-Multicolor-Farbe 1, Anthrazit
    lda #3
    sta $d028 ; VIC: Sprite-1-Farbe
    lda #2
    sta $d01d ; VIC: Sprite 1 horizontal auf 2x verbreitern
    lda #0
    sta $d017 ; VIC: keine vertikale Sprite-Verdopplung
    rts

ClearScreen:
; $0400-$07FF ist der Bildschirm; $D800-$DBFF ist das Farb-RAM.
    ldx #0
    lda #32
ClearScreenChars:
    sta $0400,x
    sta $0500,x
    sta $0600,x
    sta $0700,x
    inx
    bne ClearScreenChars
    lda #0
    ldx #0
ClearScreenColors:
    sta $d800,x
    sta $d900,x
    sta $da00,x
    sta $db00,x
    inx
    bne ClearScreenColors
    rts

; ------------------------------------------------------------
; Titel, HUD und Spielfeld
; ------------------------------------------------------------

DrawHeader:
; Die Wortmarke entspricht dem Remote-Layout: zwei kompakte Zeilen oben.
    lda #97
    sta SCREEN+18
    lda #98
    sta SCREEN+19
    lda #99
    sta SCREEN+20
    sta SCREEN+21
    lda #8
    sta COLOR_RAM+18
    lda #14
    sta COLOR_RAM+19
    lda #8
    sta COLOR_RAM+20
    sta COLOR_RAM+21

    lda #100
    sta SCREEN+56
    lda #101
    sta SCREEN+57
    lda #102
    sta SCREEN+58
    lda #103
    sta SCREEN+59
    lda #98
    sta SCREEN+60
    lda #104
    sta SCREEN+61
    lda #105
    sta SCREEN+62
    ldx #0
DrawWordmarkColors:
    lda WordmarkColors,x
    sta COLOR_RAM+56,x
    inx
    cpx #7
    bne DrawWordmarkColors
    rts

DrawHUD:
; Feste Bildschirmcodes fuer das HUD, danach die veraenderlichen Ziffern.
    ldx #0
DrawHUDLoop:
    lda HUDText,x
    sta SCREEN+88,x
    lda #0
    sta COLOR_RAM+88,x
    inx
    cpx #HUDTextEnd-HUDText
    bne DrawHUDLoop
    lda ScoreThousands
    clc
    adc #'0'
    sta SCREEN+95
    lda ScoreHundreds
    clc
    adc #'0'
    sta SCREEN+96
    lda ScoreTens
    clc
    adc #'0'
    sta SCREEN+97
    lda Lives
    clc
    adc #'0'
    sta SCREEN+110
    lda #'0'
    sta SCREEN+115
    lda LevelNumber
    clc
    adc #'0'
    sta SCREEN+116
    rts

DrawPrompt:
    ldx #0
DrawPromptLoop:
    lda PromptText,x
    sta SCREEN+133,x
    lda #6
    sta COLOR_RAM+133,x
    inx
    cpx #PromptTextEnd-PromptText
    bne DrawPromptLoop
    rts

ClearPrompt:
    ldx #0
    lda #32
ClearPromptLoop:
    sta SCREEN+133,x
    lda #0
    sta COLOR_RAM+133,x
    lda #32
    inx
    cpx #PromptTextEnd-PromptText
    bne ClearPromptLoop
    rts

DrawTagline:
    ldx #0
DrawTaglineLoop:
    lda TaglineText,x
    sta SCREEN+923,x
    lda #0
    sta COLOR_RAM+923,x
    inx
    cpx #TaglineTextEnd-TaglineText
    bne DrawTaglineLoop
    rts

DrawBrickRows:
; Die 38x5-Maske zeichnet SINNHALTIG! mit breiten, klaren Pixelbuchstaben.
    lda #0
    sta RowIndex
DrawBand:
    ldx RowIndex
    lda BrickColors,x
    sta TileColor
    lda BrickTiles,x
    sta TileGlyph
    txa
    clc
    adc #4
    sta RowNumber
    jsr SetRowPointers
    ldx RowIndex
    lda LogoRowLow,x
    sta LOGO_PTR
    lda LogoRowHigh,x
    sta LOGO_PTR+1
    ldx #0
DrawLogoPixel:
    txa
    tay
    lda (LOGO_PTR),y
    cmp #'1'
    bne LogoPixelDone
    txa
    clc
    adc #1
    tay
    lda TileGlyph
    sta (SCREEN_PTR),y
    lda TileColor
    sta (COLOR_PTR),y
LogoPixelDone:
    inx
    cpx #38
    bne DrawLogoPixel
    inc RowIndex
    lda RowIndex
    cmp #5
    bne DrawBand
    rts

SetRowPointers:
    ldx RowNumber
    lda ScreenRowLow,x
    sta SCREEN_PTR
    sta COLOR_PTR
    lda ScreenRowHigh,x
    sta SCREEN_PTR+1
    clc
    adc #$d4
    sta COLOR_PTR+1
    rts

; ------------------------------------------------------------
; Rastergetaktete Steuerung und Sprites
; ------------------------------------------------------------

WaitFrame:
; VIC $D012 ist die Rasterzeile. Auf $F8 synchronisiert jede Runde auf PAL.
WaitRasterLeave:
    lda $d012
    cmp #$f8
    beq WaitRasterLeave
WaitRasterHit:
    lda $d012
    cmp #$f8
    bne WaitRasterHit
    rts

ReadJoystick:
; CIA1 $DC00 liefert Joystick-Port 2, aktiv-low fuer links/rechts/Feuer.
    lda JOY_PORT_2
    and #$04
    beq MovePaddleLeft
    lda JOY_PORT_2
    and #$08
    beq MovePaddleRight
    rts
MovePaddleLeft:
    lda PaddleX
    cmp #12
    beq JoystickDone
    dec PaddleX
    rts
MovePaddleRight:
    lda PaddleX
    cmp #144
    beq JoystickDone
    inc PaddleX
JoystickDone:
    rts

UpdateSprites:
; VIC $D000/$D001: Sprite-0-X/Y; $D010 erweitert X auf 9 Bit.
    lda #0
    sta SpriteXHigh
    lda BallX
    cmp #120
    bcc BallXLow
    sec
    sbc #128
    asl
    clc
    adc #16
    sta $d000 ; VIC: X-Low von Sprite 0
    lda #1
    sta SpriteXHigh
    jmp BallYPosition
BallXLow:
    asl
    clc
    adc #16
    sta $d000 ; VIC: X-Koordinate Sprite 0, Bits 0-7
BallYPosition:
    lda BallY
    asl
    clc
    adc #44
    sta $d001 ; VIC: Y-Koordinate Sprite 0

; VIC $D002/$D003: Sprite-1-X/Y; $D01D verbreitert den Schlaeger auf 48 Pixel.
    lda PaddleX
    cmp #126
    bcc PaddleXLow
    sec
    sbc #128
    asl
    clc
    adc #4
    sta $d002 ; VIC: X-Koordinate Sprite 1, Bits 0-7
    lda SpriteXHigh
    ora #2
    sta SpriteXHigh
    jmp PaddleYPosition
PaddleXLow:
    asl
    clc
    adc #4
    sta $d002 ; VIC: X-Koordinate Sprite 1, Bits 0-7
PaddleYPosition:
    lda #226
    sta $d003 ; VIC: Y-Koordinate Sprite 1
; $D010 enthaelt die X-High-Bits beider Sprites; $D015 schaltet beide ein.
    lda SpriteXHigh
    sta $d010 ; VIC: X-High-Bits von Sprites 0/1
    lda #3
    sta $d015 ; VIC: Sprites 0 und 1 sichtbar
    rts

; ------------------------------------------------------------
; Ballbewegung, Kollision und Punkte
; ------------------------------------------------------------

StepBall:
; Ballkoordinaten nutzen 1/4 Zeichenzelle (=2 Pixel) pro Schritt.
; AngleRate gibt die X-Schritte pro 8 Bewegungsschritte an.
    lda BallX
    sta NextX
    lda BallY
    sta NextY
    lda BallDX
    beq MoveBallY
    lda MotionToggle
    clc
    adc AngleRate
    cmp #8
    bcc StoreMotionPhase
    sec
    sbc #8
    sta MotionToggle
    jmp MoveBallX
StoreMotionPhase:
    sta MotionToggle
MoveBallY:
    lda BallY
    clc
    adc BallDY
    sta NextY
    jmp CheckTopWall
MoveBallX:
    lda BallX
    clc
    adc BallDX
    sta NextX
CheckSideWall:
    lda NextX
    cmp #4
    bcs CheckRightWall
    lda #4
    sta NextX
    lda #1
    sta BallDX
    jsr SoundWall
CheckRightWall:
    lda NextX
    cmp #156
    bcc CheckTopWall
    lda #152
    sta NextX
    lda #$ff
    sta BallDX
    jsr SoundWall
CheckTopWall:
    lda NextY
    cmp BallY
    beq CheckBottom
    lda NextY
    cmp #12
    bcs CheckBottom
    lda #12
    sta NextY
    lda #1
    sta BallDY
    jsr SoundWall
CheckBottom:
    lda NextY
    cmp #88
    bcc CheckPaddle
    jmp LoseLife

CheckPaddle:
; Der Ball trifft den Schlaeger ab Zeile 21. Die Kanten steuern den Abprall.
    lda NextY
    cmp BallY
    beq CheckHorizontalBrick
    lda NextY
    cmp #84
    bcc CheckHorizontalBrick
    lda BallDY
    bmi CheckHorizontalBrick
    lda NextX
    lsr
    lsr
    sta TempValue
    lda PaddleX
    lsr
    lsr
    sta TempValue2
    lda TempValue2
    sec
    sbc #3
    sta TempValue3
    lda TempValue
    cmp TempValue3
    bcc CheckHorizontalBrick
    lda TempValue2
    clc
    adc #3
    sta TempValue3
    lda TempValue
    cmp TempValue3
    bcc PaddleHit
    beq PaddleHit
    jmp CheckHorizontalBrick
PaddleHit:
    lda TempValue
    cmp TempValue2
    beq PaddleAngleCenter
    bcc PaddleAngleLeft
    lda #1
    sta BallDX
    jmp PaddleSetAngle
PaddleAngleLeft:
    lda #$ff
    sta BallDX
PaddleSetAngle:
    lda TempValue
    sec
    sbc TempValue2
    bcs PaddleOffsetReady
    eor #$ff
    clc
    adc #1
PaddleOffsetReady:
    cmp #2
    bcc PaddleAngleShallow
    beq PaddleAngleMedium
    lda #6
    sta AngleRate
    jmp PaddleBounce
PaddleAngleShallow:
    lda #2
    sta AngleRate
    jmp PaddleBounce
PaddleAngleMedium:
    lda #4
    sta AngleRate
    jmp PaddleBounce
PaddleAngleCenter:
    lda #0
    sta BallDX
    sta AngleRate
PaddleBounce:
    lda #$ff
    sta BallDY
    lda #0
    sta MotionToggle
    jsr SoundPaddle

CheckHorizontalBrick:
    lda NextX
    cmp BallX
    beq CheckVerticalBrick
    lda NextX
    lsr
    lsr
    sta HitX
    lda BallY
    lsr
    lsr
    sta HitY
    jsr TestBrick
    bne CheckVerticalBrick
    jsr RemoveBrick
    lda BallDX
    eor #$fe
    sta BallDX
    lda BallX
    sta NextX

CheckVerticalBrick:
    lda NextY
    cmp BallY
    beq CommitBallPosition
    lda BallX
    lsr
    lsr
    sta HitX
    lda NextY
    lsr
    lsr
    sta HitY
    jsr TestBrick
    bne CommitBallPosition
    jsr RemoveBrick
    lda BallDY
    eor #$fe
    sta BallDY
    lda BallY
    sta NextY

CommitBallPosition:
    lda NextX
    sta BallX
    lda NextY
    sta BallY
    rts

TestBrick:
; Bildschirmcodes $60 und $6A markieren die fuenffarbigen Pixel-Ziegel.
    ldx HitY
    lda ScreenRowLow,x
    clc
    adc HitX
    sta SCREEN_PTR
    sta COLOR_PTR
    lda ScreenRowHigh,x
    adc #0
    sta SCREEN_PTR+1
    clc
    adc #$d4
    sta COLOR_PTR+1
    ldy #0
    lda (SCREEN_PTR),y
    cmp #TILE
    beq BrickFound
    cmp #TILE_ORANGE
    rts
BrickFound:
    lda #0
    rts

RemoveBrick:
; Ein getroffener Pixel-Ziegel wird aus Bildschirm und Farb-RAM geloescht.
    jsr SetHitPointers
    ldy #0
    lda #32
    sta (SCREEN_PTR),y
    lda #0
    sta (COLOR_PTR),y
    lda BricksLow
    bne DecrementBrickCount
    dec BricksHigh
DecrementBrickCount:
    dec BricksLow
    jsr SoundBrick
    jsr AddScore
    lda BricksLow
    ora BricksHigh
    bne BrickRemovalDone
    jmp LevelComplete
BrickRemovalDone:
    rts

SetHitPointers:
    ldx HitY
    lda ScreenRowLow,x
    clc
    adc HitX
    sta SCREEN_PTR
    sta COLOR_PTR
    lda ScreenRowHigh,x
    adc #0
    sta SCREEN_PTR+1
    clc
    adc #$d4
    sta COLOR_PTR+1
    rts

AddScore:
    inc ScoreTens
    lda ScoreTens
    cmp #10
    bcc ScoreUpdated
    lda #0
    sta ScoreTens
    inc ScoreHundreds
    lda ScoreHundreds
    cmp #10
    bcc ScoreUpdated
    lda #0
    sta ScoreHundreds
    inc ScoreThousands
ScoreUpdated:
    jsr DrawHUD
    rts

LoseLife:
    jsr SoundLost
    dec Lives
    jsr DrawHUD
    lda Lives
    beq GameOver
    lda #START_BALL_X
    sta BallX
    lda #START_BALL_Y
    sta BallY
    lda #START_PADDLE_X
    sta PaddleX
    lda #0
    sta BallDX
    sta MotionToggle
    sta AngleRate
    lda #$ff
    sta BallDY
    lda #1
    sta StepsRemaining
    jsr UpdateSprites
    rts

; ------------------------------------------------------------
; Runde beendet
; ------------------------------------------------------------

LevelComplete:
    jsr SoundWin
    lda LevelNumber
    cmp #5
    beq FinalLevelComplete
    inc LevelNumber
    lda LevelNumber
    sta LevelSpeed
    lda #94
    sta BricksLow
    lda #0
    sta BricksHigh
    lda #START_BALL_X
    sta BallX
    lda #START_BALL_Y
    sta BallY
    lda #START_PADDLE_X
    sta PaddleX
    lda #0
    sta BallDX
    sta MotionToggle
    sta AngleRate
    lda #$ff
    sta BallDY
    jsr DrawHUD
    jsr DrawBrickRows
    jsr DrawPrompt
    jsr UpdateSprites
    ldx #$ff
    txs
    jmp WaitForStart

FinalLevelComplete:
    lda #0
    sta $d015 ; VIC: alle Spiel-Sprites ausblenden
    ldx #0
WinTextLoop:
    lda WinText,x
    sta SCREEN+94,x
    lda #6
    sta COLOR_RAM+94,x
    inx
    cpx #WinTextEnd-WinText
    bne WinTextLoop
    jmp DrawRestartText

GameOver:
    jsr SoundGameOver
    lda #0
    sta $d015 ; VIC: alle Spiel-Sprites ausblenden
    ldx #0
GameOverTextLoop:
    lda GameOverText,x
    sta SCREEN+94,x
    lda #6
    sta COLOR_RAM+94,x
    inx
    cpx #GameOverTextEnd-GameOverText
    bne GameOverTextLoop
DrawRestartText:
    ldx #0
RestartTextLoop:
    lda RestartText,x
    sta SCREEN+133,x
    lda #6
    sta COLOR_RAM+133,x
    inx
    cpx #RestartTextEnd-RestartText
    bne RestartTextLoop
WaitForRestart:
    jsr WaitFrame
    jsr TickSound
    lda JOY_PORT_2
    and #$10
    bne WaitForRestart
    jmp NewGame

; ------------------------------------------------------------
; SID-Soundeffekte
; ------------------------------------------------------------

SoundWall:
    lda #12
    ldx #$11
    ldy #3
    jmp StartTone
SoundBrick:
    lda #45
    ldx #$11
    ldy #6
    jmp StartTone
SoundPaddle:
    lda #24
    ldx #$11
    ldy #8
    jmp StartTone
SoundLost:
    lda #6
    ldx #$81
    ldy #18
    jmp StartTone
SoundWin:
    lda #60
    ldx #$11
    ldy #18
    jmp StartTone
SoundGameOver:
    lda #6
    ldx #$81
    ldy #18
StartTone:
; A = SID-Frequenz-High ($D401), X = Control ($D404), Y = Frame-Dauer.
    sta $d401 ; SID Stimme 1: Frequenz-High
    lda #0
    sta $d400 ; SID Stimme 1: Frequenz-Low
    stx SoundControl
    and #$fe
    sta $d404 ; SID Stimme 1: Gate kurz aus, Envelope neu starten
    lda SoundControl
    sta $d404 ; SID Stimme 1: Waveform und Gate an
    sty SoundFrames
    rts

TickSound:
; Nach Ablauf das Gate-Bit in SID $D404 loeschen und die Note ausklingen lassen.
    lda SoundFrames
    beq SoundTickDone
    dec SoundFrames
    bne SoundTickDone
    lda SoundControl
    and #$fe
    sta $d404 ; SID Stimme 1: Gate aus
SoundTickDone:
    rts

; ------------------------------------------------------------
; Tabellen und Daten
; ------------------------------------------------------------

HUDText:
    .byte 16,21,14,11,20,5,58,48,48,48,48,32,32,32,32
    .byte 12,5,2,5,14,58,48,48,32,12,22,58,48,48
HUDTextEnd:

PromptText:
    .byte 6,9,18,5,32,20,15,32,19,20,1,18,20
PromptTextEnd:

TaglineText:
    .byte 7,21,20,5,32,23,5,18,2,21,14,7,46,32,10,5,20,26
    .byte 20,32,13,9,20,32,10,15,25,19,20,9,3,11
TaglineTextEnd:

WinText:
    .byte 7,5,19,3,8,1,6,6,20,33
WinTextEnd:

GameOverText:
    .byte 7,1,13,5,32,15,22,5,18,33
GameOverTextEnd:

RestartText:
    .byte 6,9,18,5,32,61,32,14,5,21,19,20,1,18,20
RestartTextEnd:

BrickColors:
; Farb-RAM-Bit 3 aktiviert Multicolor; die unteren drei Bits waehlen den Farbton.
    .byte 11,14,10,8,15
BrickTiles:
    .byte TILE,TILE,TILE,TILE_ORANGE,TILE

WordmarkColors:
    .byte 8,14,8,8,14,8,14

; Screenbasis jeder Zeile. Damit braucht die Kollision keine langsame
; Multiplikation fuer row*40 im laufenden Spiel.
ScreenRowLow:
    .byte $00,$28,$50,$78,$a0,$c8,$f0,$18,$40,$68
    .byte $90,$b8,$e0,$08,$30,$58,$80,$a8,$d0,$f8
    .byte $20,$48,$70,$98,$c0
ScreenRowHigh:
    .byte $04,$04,$04,$04,$04,$04,$04,$05,$05,$05
    .byte $05,$05,$05,$06,$06,$06,$06,$06,$06,$06
    .byte $07,$07,$07,$07,$07

; Die 38 Spalten ergeben zehn Grossbuchstaben und ein Ausrufezeichen.
LogoRow0:
    .text "11101010010100101010010010011101011101"
LogoRow1:
    .text "10001011010110101010101010001001010001"
LogoRow2:
    .text "11101010110101101110111010001001010101"
LogoRow3:
    .text "00101010010100101010101010001001010100"
LogoRow4:
    .text "11101010010100101010101011001001011101"
LogoRowLow:
    .byte <LogoRow0,<LogoRow1,<LogoRow2,<LogoRow3,<LogoRow4
LogoRowHigh:
    .byte >LogoRow0,>LogoRow1,>LogoRow2,>LogoRow3,>LogoRow4

; Multicolor: 00 Hintergrund, 01 Orange, 10 Anthrazit, 11 Zellfarbe.
BrandGlyphs:
    .byte $55,$ff,$ff,$ff,$ff,$ff,$ff,$aa
    .byte $00,$28,$80,$28,$08,$a8,$00,$00
    .byte $30,$00,$30,$30,$30,$30,$3c,$00
    .byte $00,$a8,$a8,$a8,$a8,$a8,$00,$00
    .byte $80,$80,$a8,$a8,$88,$88,$88,$00
    .byte $00,$3c,$0c,$3c,$cc,$3c,$00,$00
    .byte $28,$08,$08,$08,$08,$08,$28,$00
    .byte $20,$20,$a8,$20,$20,$28,$08,$00
    .byte $00,$28,$88,$88,$28,$08,$28,$00
    .byte $30,$30,$30,$30,$30,$00,$30,$00
    .byte $55,$55,$55,$55,$55,$55,$55,$aa

; VIC-II-Sprites belegen immer 64 Bytes; das letzte Byte dient als Padding.
BallSprite:
    .byte 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    .byte 0,24,0,0,60,0,0,126,0,0,126,0,0,126,0,0,60,0,0,24,0
    .byte 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    .byte 0,0,0
    .byte 0

PaddleSprite:
    .byte 0,0,0
    .byte $15,$55,$50
    .byte $2f,$ff,$f8
    .byte $2f,$ff,$f8
    .byte $2f,$ff,$f8
    .byte $2f,$ff,$f8
    .byte $2a,$aa,$a8
    .byte 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    .byte 0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0
    .byte 0

; Veraenderliche Spielwerte liegen ausserhalb der Zero Page fuer bessere Lesbarkeit.
SavedMemoryPort: .byte 0
RowNumber:       .byte 0
RowIndex:        .byte 0
TileColor:       .byte 0
TileGlyph:       .byte TILE
PaddleX:         .byte START_PADDLE_X
TempValue3:      .byte 0
BallX:           .byte START_BALL_X
BallY:           .byte START_BALL_Y
BallDX:          .byte 0
BallDY:          .byte $ff
NextX:           .byte 0
NextY:           .byte 0
HitX:            .byte 0
HitY:            .byte 0
TempValue:       .byte 0
TempValue2:      .byte 0
SpriteXHigh:     .byte 0
MotionToggle:    .byte 0
AngleRate:       .byte 0
BricksLow:       .byte 94
BricksHigh:      .byte 0
LevelNumber:     .byte 1
LevelSpeed:      .byte 1
StepsRemaining:  .byte 0
ScoreThousands:  .byte 0
ScoreHundreds:   .byte 0
ScoreTens:       .byte 0
Lives:           .byte 3
SoundControl:    .byte 0
SoundFrames:     .byte 0
