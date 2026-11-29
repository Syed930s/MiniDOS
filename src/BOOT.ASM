macro pusha {
    push ax cx dx bx sp bp si di
}
macro popa {
    pop di si bp bx bx dx cx ax
}
macro shrn r,n {
    repeat n
    shr r,1
    end repeat
}
org 7C00h

match =KB, KB { KB equ 360 }

if KB = 180
    SPC=1
    ROOTENT=64
    TOTAL=360
    MEDIA=0FCh
    HEADS=1
else
    SPC=2
    ROOTENT=112
    TOTAL=720
    MEDIA=0FDh
    HEADS=2
end if

FATSZ=2
SPT=9
ROOTLBA=1+2*FATSZ
ROOTSECS=ROOTENT/16
DATALBA=ROOTLBA+ROOTSECS
ROOT equ 7E00h
FAT equ 9A00h
KSEG equ 60h

jmp short start
nop
db "MiniDOS "
dw 512
db SPC
dw 1
db 2
dw ROOTENT,TOTAL
db MEDIA
dw FATSZ,SPT,HEADS
dd 0,0
drive db 0
db 0,29h
dd 12345678h
db "MINIDOS    ","FAT12   "

start:
    cli
    xor ax,ax
    mov ds,ax
    mov es,ax
    mov ss,ax
    mov sp,7C00h
    sti
    cld
    jmp 0:main
main:
    mov [drive],dl
    mov si,msg
    call print
    mov ax,ROOTLBA
    mov bx,ROOT
    mov cx,ROOTSECS
@@: call read
    inc ax
    add bh,2
    loop @b
    mov ax,1
    mov bx,FAT
    mov cl,FATSZ
@@: call read
    inc ax
    add bh,2
    loop @b
    mov di,ROOT
    mov dx,ROOTENT
find:
    mov si,name
    mov cl,11
    push di
    repe cmpsb
    pop di
    je short found
    add di,32
    dec dx
    jnz short find
fail:
    mov si,emsg
    call print
    xor ax,ax
    int 16h
    int 19h
found:
    mov ax,KSEG
    mov es,ax
    mov ax,[di+26]
ldfile:
    push ax
    sub ax,2
    if SPC=2
    shl ax,1
    end if
    add ax,DATALBA
    mov cx,SPC
@@: xor bx,bx
    call read
    inc ax
    mov bx,es
    add bx,32
    mov es,bx
    loop @b
    pop ax
    mov bx,ax
    shr bx,1
    add bx,ax
    test al,1
    mov ax,[bx+FAT]
    jz short @f
    shrn ax,4
@@: and ax,0FFFh
    cmp ax,0FF8h
    jb short ldfile
    mov dl,[drive]
    jmp KSEG:0

read:
    pusha
    mov di,3
.try:
    pusha
    mov cl,SPT
    div cl
    mov cl,ah
    inc cl
    mov ah,0
    mov dh,HEADS
    div dh
    mov ch,al
    mov dh,ah
    mov dl,[drive]
    mov ax,201h
    int 13h
    popa
    jnc short .ok
    pusha
    xor ax,ax
    mov dl,[drive]
    int 13h
    popa
    dec di
    jnz short .try
    jmp fail
.ok:
    popa
    ret

print:
    lodsb
    test al,al
    jz short .done
    mov ah,0Eh
    mov bx,7
    int 10h
    jmp print
.done:
    ret

msg db "Starting MiniDOS...",13,10,0
emsg db "Boot failed",0
name db "MINIDOS SYS"

times 510-($-$$) db 0
dw 0AA55h
