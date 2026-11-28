org 7C00h
ROOT equ 7E00h
FAT equ 9A00h
KSEG equ 60h

jmp short start
nop
db "MiniDOS "
dw 512
db 1
dw 1
db 2
dw 224,2880
db 0F0h
dw 9,18,2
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
    mov ax,19
    mov bx,ROOT
    mov cx,14
@@: call read
    inc ax
    add bh,2
    loop @b
    mov ax,1
    mov bx,FAT
    mov cl,9
@@: call read
    inc ax
    add bh,2
    loop @b
    mov di,ROOT
    mov dx,224
find:
    mov si,name
    mov cl,11
    push di
    repe cmpsb
    pop di
    je found
    add di,32
    dec dx
    jnz find
fail:
    mov si,emsg
    call print
    xor ax,ax
    int 16h
    int 19h
found:
    mov ax,[di+26]
    push KSEG
    pop es
ldfile:
    push ax
    add ax,31
    xor bx,bx
    call read
    mov ax,es
    add ax,32
    mov es,ax
    pop ax
    mov bx,ax
    shr bx,1
    add bx,ax
    test al,1
    mov ax,[bx+FAT]
    jz @f
    shr ax,4
@@: and ax,0FFFh
    cmp ax,0FF8h
    jb ldfile
    mov dl,[drive]
    jmp KSEG:0

read:
    pusha
    mov di,3
.try:
    pusha
    mov cl,18
    div cl
    mov cl,ah
    inc cl
    mov dh,0
    shr al,1
    adc dh,0
    mov ch,al
    mov dl,[drive]
    mov ax,201h
    int 13h
    popa
    jnc .ok
    pusha
    xor ax,ax
    mov dl,[drive]
    int 13h
    popa
    dec di
    jnz .try
    jmp fail
.ok:
    popa
    ret

print:
    lodsb
    test al,al
    jz .done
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
