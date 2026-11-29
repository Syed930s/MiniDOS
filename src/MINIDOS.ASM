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
macro shln r,n {
    repeat n
    shl r,1
    end repeat
}
org 0
KSEG equ 60h
HSIZE equ 16

init:
    cli
    mov ax,cs
    mov ds,ax
    mov es,ax
    xor bx,bx
    mov ss,bx
    mov sp,7C00h
    cld
    mov di,bss
    mov cx,kend-bss
    xor al,al
    rep stosb
    mov [drive],dl
    push ds
    xor ax,ax
    mov ds,ax
    mov si,7C0Dh
    mov al,[si]
    mov bx,[si+4]
    mov cx,[si+6]
    mov dl,[si+13]
    pop ds
    mov [spc],al
    shr al,1
    mov [shift],al
    mov [rootent],bx
    mov [heads],dl
    mov ax,5
    shrn bx,4
    add ax,bx
    mov [datalba],ax
    sub cx,ax
    mov ax,cx
    mov cl,[shift]
    shr ax,cl
    add ax,2
    mov [maxclus],ax
    mov word [cached],-1
    int 12h
    mov cl,6
    shl ax,cl
    mov [memtop],ax
    mov word [free],KSEG+(kend+15)/16
    xor ax,ax
    mov es,ax
    mov word [es:80h],int20
    mov [es:82h],cs
    mov word [es:84h],int21
    mov [es:86h],cs
    sti
    push cs
    pop es
    mov ax,1
    mov bx,fat
    mov di,201h
    call disk
    jc short @f
    inc ax
    add bh,2
    call disk
@@: jnc short @f
    jmp die
@@: mov dx,shell
    mov ax,4B00h
    int 21h
die:
    mov si,badshell
@@: lodsb
    test al,al
    jz short $
    call putc
    jmp @b

int20:
    mov ah,4Ch
int21:
    pusha
    push ds
    push es
    mov bp,sp
    cld
    sti
    push cs
    pop ds
    and byte [bp+24],0FEh
    mov si,table
.scan:
    cmp byte [si],0
    je short .bad
    cmp [si],ah
    je short .hit
    add si,3
    jmp .scan
.bad:
    mov ax,1
    stc
    jmp .done
.hit:
    mov di,[si+1]
    mov ax,[bp+18]
    mov bx,[bp+12]
    mov cx,[bp+16]
    mov dx,[bp+14]
    call di
.done:
    jnc short exit
    mov [bp+18],ax
    or byte [bp+24],1
exit:
    pop es
    pop ds
    popa
    iret

putc:
    pusha
    mov ah,0Eh
    mov bx,7
    int 10h
    popa
    ret

f_putc:
    mov al,dl
    call putc
    clc
    ret

f_getc:
    xor ax,ax
    int 16h
    mov [bp+18],al
    clc
    ret

f_puts:
    mov si,dx
    mov es,[bp+2]
@@: mov al,[es:si]
    inc si
    cmp al,'$'
    je short @f
    call putc
    jmp @b
@@: clc
    ret

f_input:
    mov es,[bp+2]
    mov di,dx
    xor cx,cx
.key:
    xor ax,ax
    int 16h
    cmp al,13
    je short .end
    cmp al,8
    je short .bs
    cmp al,32
    jb short .key
    mov bl,[es:di]
    dec bl
    cmp cl,bl
    jae short .key
    mov bx,cx
    mov [es:di+bx+2],al
    inc cx
    call putc
    jmp .key
.bs:
    jcxz .key
    dec cx
    call putc
    mov al,' '
    call putc
    mov al,8
    call putc
    jmp .key
.end:
    call putc
    mov [es:di+1],cl
    mov bx,cx
    mov byte [es:di+bx+2],13
    clc
    ret

f_setdta:
    mov [dta],dx
    mov ax,[bp+2]
    mov [dta+2],ax
    clc
    ret

bcd:
    mov ah,al
    shrn ah,4
    and al,0Fh
    aad
    ret

f_date:
    mov ah,4
    int 1Ah
    mov al,ch
    call bcd
    mov bl,100
    mul bl
    mov bx,ax
    mov al,cl
    call bcd
    mov ah,0
    add bx,ax
    mov [bp+16],bx
    mov al,dh
    call bcd
    mov [bp+15],al
    mov al,dl
    call bcd
    mov [bp+14],al
    clc
    ret

f_time:
    mov ah,2
    int 1Ah
    mov al,ch
    call bcd
    mov [bp+17],al
    mov al,cl
    call bcd
    mov [bp+16],al
    mov al,dh
    call bcd
    mov [bp+15],al
    mov byte [bp+14],0
    clc
    ret

f_chdir:
    mov es,[bp+2]
    mov si,dx
    mov ax,[es:si]
    cmp ax,'\'
    je short @f
    cmp ax,'.'
    je short @f
    test al,al
    jz short @f
    mov ax,3
    stc
    ret
@@: clc
    ret

f_getcwd:
    mov es,[bp+2]
    mov si,[bp+6]
    mov byte [es:si],0
    clc
    ret

f_resize:
    mov ax,[bp+0]
    add ax,bx
    mov [free],ax
    clc
    ret

disk:
    pusha
    mov si,3
.try:
    pusha
    mov cl,9
    div cl
    mov cl,ah
    inc cl
    mov ah,0
    div byte [heads]
    mov ch,al
    mov dh,ah
    mov dl,[drive]
    mov ax,di
    int 13h
    popa
    jnc short .ok
    pusha
    xor ax,ax
    mov dl,[drive]
    int 13h
    popa
    dec si
    jnz short .try
    stc
.ok:
    popa
    ret

readsec:
    cmp ax,[cached]
    je short .hit
    mov [cached],ax
    pusha
    push es
    push cs
    pop es
    mov bx,sec
    mov di,201h
    call disk
    pop es
    popa
    jnc short .out
    mov word [cached],-1
    mov ax,1Fh
.out:
    ret
.hit:
    clc
    ret

writesec:
    pusha
    push es
    push cs
    pop es
    mov ax,[cached]
    mov bx,sec
    mov di,301h
    call disk
    pop es
    popa
    jnc short @f
    mov word [cached],-1
    mov ax,1Dh
@@: ret

flush:
    pusha
    push es
    push cs
    pop es
    cmp byte [dirty],0
    je short .ok
    mov ax,1
    mov di,301h
.copy:
    mov bx,fat
    call disk
    jc short .out
    inc ax
    add bh,2
    call disk
    jc short .out
    inc ax
    cmp al,5
    jb short .copy
    mov byte [dirty],0
.ok:
    clc
.out:
    pop es
    popa
    ret

fatget:
    push bx
    mov bx,ax
    shr bx,1
    add bx,ax
    test al,1
    mov ax,word [fat+bx]
    jz short @f
    shrn ax,4
@@: and ax,0FFFh
    pop bx
    ret

fatset:
    pusha
    mov bx,ax
    shr bx,1
    add bx,ax
    test al,1
    mov cx,0F000h
    jz short @f
    shln dx,4
    mov cx,000Fh
@@: and word [fat+bx],cx
    not cx
    and dx,cx
    or word [fat+bx],dx
    mov byte [dirty],1
    popa
    ret

alloc:
    push cx
    mov cx,2
@@: mov ax,cx
    call fatget
    test ax,ax
    jz short @f
    inc cx
    cmp cx,[maxclus]
    jb short @b
    pop cx
    mov ax,5
    stc
    ret
@@: mov ax,cx
    push dx
    mov dx,0FFFh
    call fatset
    pop dx
    pop cx
    clc
    ret

freechain:
    cmp ax,2
    jb short @f
    cmp ax,0FF0h
    jae short @f
    mov bx,ax
    call fatget
    xchg ax,bx
    xor dx,dx
    call fatset
    mov ax,bx
    jmp freechain
@@: ret

parse:
    pusha
    push es
    push cs
    pop es
    mov di,pat
    mov cx,11
    mov al,' '
    rep stosb
    mov di,pat
    mov cl,8
    cmp byte [si+1],':'
    jne short @f
    add si,2
@@: cmp byte [si],'\'
    jne short .next
    inc si
.next:
    lodsb
    cmp al,' '
    jbe short .end
    cmp al,'.'
    jne short @f
    mov di,pat+8
    mov cx,3
    jmp .next
@@: cmp al,'*'
    jne short @f
    mov al,'?'
    rep stosb
    jmp .next
@@: jcxz .next
    cmp al,'a'
    jb short @f
    cmp al,'z'
    ja short @f
    sub al,32
@@: stosb
    dec cx
    jmp .next
.end:
    pop es
    popa
    ret

userparse:
    push ds
    mov si,dx
    mov ds,[bp+2]
    call parse
    pop ds
    ret

dirent:
    mov ax,cx
    shrn ax,4
    add ax,5
    call readsec
    mov di,cx
    and di,15
    shln di,5
    lea di,[di+sec]
    ret

find:
    cmp cx,[rootent]
    jae short .none
    call dirent
    jc short .out
    mov al,[di]
    test al,al
    jz short .none
    cmp al,0E5h
    je short .next
    test byte [di+11],8
    jnz short .next
    xor bx,bx
.cmp:
    mov al,[pat+bx]
    cmp al,'?'
    je short @f
    cmp al,[di+bx]
    jne short .next
@@: inc bx
    cmp bl,11
    jb short .cmp
    clc
.out:
    ret
.next:
    inc cx
    jmp find
.none:
    mov ax,2
    stc
    ret

newhandle:
    mov si,files
    mov ax,5
@@: cmp byte [si],0
    je short @f
    add si,HSIZE
    inc ax
    cmp ax,9
    jb short @b
    mov ax,4
    stc
@@: ret

handle:
    mov si,bx
    sub si,5
    cmp si,4
    jae short .bad
    shln si,4
    add si,files
    cmp byte [si],0
    je short .bad
    clc
    ret
.bad:
    mov ax,6
    stc
    ret

openent:
    call newhandle
    jc short .out
    mov [bp+18],ax
    mov word [si],1
    mov [si+2],cx
    mov ax,[di+26]
    mov [si+4],ax
    mov ax,[di+28]
    mov [si+6],ax
    mov ax,[di+30]
    mov [si+8],ax
    xor ax,ax
    mov [si+10],ax
    mov [si+12],ax
.out:
    ret

f_open:
    call userparse
openpat:
    xor cx,cx
    call find
    jc short @f
    test byte [di+11],10h
    jz short openent
    mov ax,5
    stc
@@: ret

f_create:
    call userparse
    mov di,pat
    mov cx,11
    mov al,'?'
    push cs
    pop es
    repne scasb
    je short .badname
    cmp byte [pat],' '
    je short .badname
    call newhandle
    jc short .out
    xor cx,cx
    call find
    jc short .free
    test byte [di+11],11h
    jnz short .badname
    mov ax,[di+26]
    call freechain
    jmp .make
.badname:
    mov ax,5
    stc
.out:
    ret
.free:
    xor cx,cx
@@: call dirent
    jc short .out
    cmp byte [di],0
    je short .make
    cmp byte [di],0E5h
    je short .make
    inc cx
    cmp cx,[rootent]
    jb short @b
    jmp .badname
.make:
    push cx
    push di
    push cs
    pop es
    xor al,al
    mov cx,32
    rep stosb
    pop di
    push di
    mov si,pat
    mov cl,11
    rep movsb
    pop di
    pop cx
    mov byte [di+11],20h
    call writesec
    jc short .out
    call flush
    jc short .out
    jmp openent

f_close:
    call handle
    jc short .out
    test byte [si],2
    jz short .free
    mov cx,[si+2]
    call dirent
    jc short .out
    mov ax,[si+4]
    mov [di+26],ax
    mov ax,[si+6]
    mov [di+28],ax
    mov ax,[si+8]
    mov [di+30],ax
    call writesec
    jc short .out
    call flush
    jc short .out
.free:
    mov byte [si],0
    clc
.out:
    ret

getclus:
    push bx
    push cx
    push dx
    mov ax,[si+10]
    mov dx,[si+12]
    mov al,ah
    mov ah,0
    shr ax,1
    mov dh,dl
    mov dl,0
    shr dx,1
    or ax,dx
    mov cl,[shift]
    shr ax,cl
    mov cx,ax
    mov ax,[si+4]
    cmp ax,2
    jae short .walk
    cmp byte [wr],1
    jne short .fail
    call alloc
    jc short .out
    mov [si+4],ax
.walk:
    jcxz .ok
.next:
    mov bx,ax
    call fatget
    cmp ax,2
    jb short .fail
    cmp ax,0FF8h
    jb short .step
    cmp byte [wr],1
    jne short .fail
    call alloc
    jc short .out
    mov dx,ax
    xchg ax,bx
    call fatset
    mov ax,dx
.step:
    loop .next
.ok:
    clc
    jmp .out
.fail:
    stc
.out:
    pop dx
    pop cx
    pop bx
    ret

transfer:
    xor bx,bx
.loop:
    test cx,cx
    jnz short ..n1
    jmp .end
..n1:
    call getclus
    jnc short ..n2
    jmp .end
..n2:
    sub ax,2
    push cx
    mov cl,[shift]
    shl ax,cl
    mov dx,[si+10]
    mov dl,dh
    mov dh,0
    shr dx,1
    mov cl,[spc]
    dec cl
    and dl,cl
    pop cx
    add al,dl
    adc ah,0
    add ax,[datalba]
    call readsec
    jnc short ..n3
    jmp .end
..n3:
    mov dx,[si+10]
    and dx,511
    mov ax,512
    sub ax,dx
    cmp ax,cx
    jbe short @f
    mov ax,cx
@@: pusha
    push ds
    push es
    mov cx,ax
    mov si,dx
    add si,sec
    mov di,[uoff]
    add di,bx
    mov es,[useg]
    cmp byte [wr],1
    jne short @f
    xchg si,di
    push es
    push ds
    pop es
    pop ds
@@: rep movsb
    pop es
    pop ds
    popa
    add bx,ax
    sub cx,ax
    add [si+10],ax
    adc word [si+12],0
    cmp byte [wr],1
    je short ..n4
    jmp .loop
..n4:
    call writesec
    jc short .end
    or byte [si],2
    mov ax,[si+10]
    mov dx,[si+12]
    cmp dx,[si+8]
    jae short ..n5
    jmp .loop
..n5:
    ja short @f
    cmp ax,[si+6]
    ja short ..n6
    jmp .loop
..n6:
@@: mov [si+6],ax
    mov [si+8],dx
    jmp .loop
.end:
    mov ax,bx
    ret

userbuf:
    mov [uoff],dx
    mov ax,[bp+2]
    mov [useg],ax
    ret

readh:
    mov byte [wr],0
    mov ax,[si+6]
    mov dx,[si+8]
    sub ax,[si+10]
    sbb dx,[si+12]
    jc short .eof
    jz short ..n7
    jmp transfer
..n7:
    cmp ax,cx
    jb short ..n8
    jmp transfer
..n8:
    mov cx,ax
    jmp transfer
.eof:
    xor cx,cx
    jmp transfer

f_read:
    call handle
    jc short @f
    call userbuf
    call readh
    mov [bp+18],ax
    clc
@@: ret

f_write:
    dec bx
    cmp bx,2
    jae short .file
    mov es,[bp+2]
    mov si,dx
    mov [bp+18],cx
    jcxz .done
@@: mov al,[es:si]
    inc si
    call putc
    loop @b
.done:
    clc
    ret
.file:
    inc bx
    call handle
    jc short @f
    call userbuf
    mov byte [wr],1
    call transfer
    mov [bp+18],ax
    clc
@@: ret

f_delete:
    call userparse
    xor cx,cx
    mov byte [hits],0
.next:
    call find
    jc short .end
    test byte [di+11],11h
    jnz short @f
    mov ax,[di+26]
    call freechain
    mov byte [di],0E5h
    call writesec
    jc short .out
    inc byte [hits]
@@: inc cx
    jmp .next
.end:
    call flush
    jc short .out
    cmp byte [hits],1
    mov ax,2
.out:
    ret

f_rename:
    push ds
    mov si,[bp+4]
    mov ds,[bp+0]
    call parse
    pop ds
    push cs
    pop es
    mov si,pat
    mov di,pat2
    mov cx,11
    rep movsb
    xor cx,cx
    call find
    jnc short .deny
    mov di,pat2
    mov cx,11
    mov al,'?'
    repne scasb
    je short .deny
    call userparse
    xor cx,cx
    call find
    jc short .out
    mov si,pat2
    mov cx,11
    push cs
    pop es
    rep movsb
    jmp writesec
.deny:
    mov ax,5
    stc
.out:
    ret

f_findfirst:
    call userparse
    les di,dword [dta]
    mov si,pat
    mov cx,11
    rep movsb
    mov word [es:di+1],0

f_findnext:
    les si,dword [dta]
    mov di,pat
    mov cx,11
@@: mov al,[es:si]
    mov [di],al
    inc si
    inc di
    loop @b
    mov cx,[es:si+1]
    call find
    mov ax,12h
    jc short .out
    inc cx
    les bx,dword [dta]
    mov [es:bx+12],cx
    mov si,di
    mov al,[si+11]
    mov [es:bx+15h],al
    mov ax,[si+22]
    mov [es:bx+16h],ax
    mov ax,[si+24]
    mov [es:bx+18h],ax
    mov ax,[si+28]
    mov [es:bx+1Ah],ax
    mov ax,[si+30]
    mov [es:bx+1Ch],ax
    lea di,[bx+1Eh]
    mov cx,8
.name:
    lodsb
    cmp al,' '
    je short @f
    stosb
@@: loop .name
    cmp byte [si],' '
    je short .term
    mov al,'.'
    stosb
    mov cl,3
.ext:
    lodsb
    cmp al,' '
    je short .term
    stosb
    loop .ext
.term:
    mov al,0
    stosb
    clc
.out:
    ret

f_exec:
    call userparse
    call openpat
    jnc short ..n9
    jmp .out
..n9:
    mov bx,[bp+18]
    call handle
    mov ax,5
    cmp word [si+8],0
    je short ..n10
    jmp .abort
..n10:
    cmp word [si+6],0FE00h
    jbe short ..n11
    jmp .abort
..n11:
    mov ax,[memtop]
    sub ax,[free]
    cmp ax,1000h
    mov ax,8
    jae short ..n12
    jmp .abort
..n12:
    mov ax,[free]
    mov [useg],ax
    mov word [uoff],100h
    mov cx,[si+6]
    push cx
    call readh
    pop cx
    mov byte [si],0
    cmp ax,cx
    mov ax,1Eh
    je short ..n13
    jmp .out_c
..n13:
    mov es,[useg]
    xor ax,ax
    xor di,di
    mov cx,64
    rep stosw
    mov word [es:0],20CDh
    mov ax,[memtop]
    mov [es:2],ax
    mov [es:0Ah],ss
    mov [es:0Ch],bp
    mov ax,[free]
    mov [es:0Eh],ax
    mov ax,[dta]
    mov [es:10h],ax
    mov ax,[dta+2]
    mov [es:12h],ax
    mov ax,[cur]
    mov [es:16h],ax
    push ds
    mov ds,ax
    mov si,80h
    mov di,si
    mov cx,64
    rep movsw
    pop ds
    mov ax,es
    mov [cur],ax
    mov word [dta],80h
    mov [dta+2],ax
    mov bx,[memtop]
    mov [free],bx
    cli
    mov ss,ax
    mov sp,0FFFEh
    sti
    mov word [ss:0FFFEh],0
    push ax
    mov bx,100h
    push bx
    mov ds,ax
    xor ax,ax
    retf
.abort:
    mov byte [si],0
.out_c:
    stc
.out:
    ret

f_exit:
    mov es,[cur]
    cmp word [es:16h],0
    jne short ..n14
    jmp die
..n14:
    mov ax,[es:0Eh]
    mov [free],ax
    mov ax,[es:10h]
    mov [dta],ax
    mov ax,[es:12h]
    mov [dta+2],ax
    mov ax,[es:16h]
    mov [cur],ax
    cli
    mov ss,[es:0Ah]
    mov sp,[es:0Ch]
    sti
    mov bp,sp
    and byte [bp+24],0FEh
    jmp exit

macro fn num,addr {
    db num
    dw addr
}

table:
    fn 02h,f_putc
    fn 08h,f_getc
    fn 09h,f_puts
    fn 0Ah,f_input
    fn 1Ah,f_setdta
    fn 2Ah,f_date
    fn 2Ch,f_time
    fn 3Bh,f_chdir
    fn 3Ch,f_create
    fn 3Dh,f_open
    fn 3Eh,f_close
    fn 3Fh,f_read
    fn 40h,f_write
    fn 41h,f_delete
    fn 47h,f_getcwd
    fn 4Ah,f_resize
    fn 4Bh,f_exec
    fn 4Ch,f_exit
    fn 4Eh,f_findfirst
    fn 4Fh,f_findnext
    fn 56h,f_rename
    db 0

shell db "COMMAND.COM",0
badshell db "Bad COMMAND.COM",0

align 2
bss:
cur rw 1
free rw 1
memtop rw 1
dta rw 2
cached rw 1
uoff rw 1
useg rw 1
drive rb 1
dirty rb 1
wr rb 1
hits rb 1
files rb 4*HSIZE
pat rb 11
pat2 rb 11
sec rb 512
fat rb 1024
rootent rw 1
datalba rw 1
maxclus rw 1
spc rb 1
shift rb 1
heads rb 1
kend:
