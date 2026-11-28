org 100h

    cld
    mov sp,stktop
    mov bx,(stktop+15)/16
    mov ah,4Ah
    int 21h
    mov dx,banner
    call print

main:
    push cs
    pop ds
    push cs
    pop es
    mov sp,stktop
    mov ah,1Ah
    mov dx,dta
    int 21h
    mov dx,prompt
    call print
    mov dx,line
    mov byte [line],127
    mov ah,0Ah
    int 21h
    call crlf
    mov bl,[line+1]
    mov bh,0
    mov byte [line+2+bx],0
    mov si,line+2
    call skip
    cmp byte [si],0
    je main
    mov dx,si
@@: mov al,[si]
    test al,al
    jz .split
    cmp al,' '
    je .cut
    cmp al,'a'
    jb .keep
    cmp al,'z'
    ja .keep
    and byte [si],0DFh
.keep:
    inc si
    jmp @b
.cut:
    mov byte [si],0
    inc si
.split:
    call skip
    mov bx,si
@@: cmp byte [bx],0
    je @f
    inc bx
    jmp @b
@@: cmp bx,si
    je @f
    dec bx
    cmp byte [bx],' '
    jne @f
    mov byte [bx],0
    jmp @b
@@: mov [args],si
    mov bx,commands
.lookup:
    cmp byte [bx],0
    je exec
    mov si,dx
@@: mov al,[bx]
    inc bx
    cmp al,[si]
    jne .miss
    inc si
    test al,al
    jnz @b
    mov si,[args]
    push main
    jmp word [bx]
.miss:
    test al,al
    jz @f
    mov al,[bx]
    inc bx
    jmp .miss
@@: add bx,2
    jmp .lookup

exec:
    mov si,dx
    mov di,fname
    mov cx,60
    xor bl,bl
@@: lodsb
    test al,al
    jz @f
    cmp al,'.'
    jne .put
    inc bx
.put:
    stosb
    loop @b
@@: test bl,bl
    jnz @f
    mov ax,'.C'
    stosw
    mov ax,'OM'
    stosw
@@: mov al,0
    stosb
    mov si,[args]
    mov di,81h
    xor cx,cx
    cmp byte [si],0
    je .end
    mov al,' '
.tail:
    stosb
    inc cx
    cmp cl,126
    jae .end
    lodsb
    test al,al
    jnz .tail
.end:
    mov al,13
    stosb
    mov [80h],cl
    mov dx,fname
    xor bx,bx
    mov ax,4B00h
    int 21h
    jnc main
    mov dx,badcmd
    call print
    jmp main

skip:
    cmp byte [si],' '
    jne @f
    inc si
    jmp skip
@@: ret

print:
    mov ah,9
    int 21h
    ret

putc:
    push ax
    push dx
    mov dl,al
    mov ah,2
    int 21h
    pop dx
    pop ax
    ret

crlf:
    mov dx,newline
    jmp print

puts:
    lodsb
    test al,al
    jz @f
    call putc
    jmp puts
@@: ret

num:
    mov bx,10
    xor cx,cx
@@: push ax
    mov ax,dx
    xor dx,dx
    div bx
    mov di,ax
    pop ax
    div bx
    push dx
    mov dx,di
    inc cx
    mov di,ax
    or di,dx
    jnz @b
@@: pop ax
    add al,'0'
    call putc
    loop @b
    ret

split:
    mov di,si
@@: mov al,[di]
    test al,al
    jz .none
    inc di
    cmp al,' '
    jne @b
    mov byte [di-1],0
    xchg si,di
    call skip
    xchg si,di
    clc
    ret
.none:
    stc
    ret

notfound:
    mov dx,nofile
    jmp print

c_cls:
    mov ax,3
    int 10h
    ret

c_ver:
    mov dx,version
    jmp print

c_echo:
    cmp byte [si],0
    je @f
    call puts
    jmp crlf
@@: mov dx,echoon
    jmp print

c_cd:
    cmp byte [si],0
    je .show
    mov dx,si
    mov ah,3Bh
    int 21h
    jc notfound
    ret
.show:
    mov dx,root
    jmp print

c_dir:
    mov dx,si
    cmp byte [si],0
    jne @f
    mov dx,all
@@: xor bp,bp
    mov ah,4Eh
    mov cx,37h
    int 21h
    jc notfound
.entry:
    mov si,dta+1Eh
    call puts
    mov cx,si
    sub cx,dta+1Eh
    neg cx
    add cx,15
@@: mov al,' '
    call putc
    loop @b
    mov ax,word [dta+1Ah]
    mov dx,word [dta+1Ch]
    call num
    call crlf
    inc bp
    mov ah,4Fh
    int 21h
    jnc .entry
    mov ax,bp
    xor dx,dx
    call num
    mov dx,files
    jmp print

c_del:
    mov dx,si
    mov ah,41h
    cmp byte [si],0
    je notfound
    int 21h
    jc notfound
    ret

c_ren:
    call split
    jc notfound
    mov dx,si
    mov ah,56h
    int 21h
    jc notfound
    ret

c_type:
    mov dx,si
    mov ax,3D00h
    int 21h
    jc notfound
    mov bx,ax
.read:
    mov ah,3Fh
    mov cx,512
    mov dx,buffer
    int 21h
    jc .close
    test ax,ax
    jz .close
    mov cx,ax
    mov ah,40h
    push bx
    mov bx,1
    int 21h
    pop bx
    jmp .read
.close:
    mov ah,3Eh
    int 21h
    jmp crlf

c_copy:
    call split
    jc notfound
    push si
    push di
@@: lodsb
    mov ah,[di]
    inc di
    or ax,2020h
    cmp al,ah
    jne @f
    cmp al,20h
    jne @b
    pop di
    pop si
    jmp .fail
@@: pop di
    pop si
    mov dx,si
    mov ax,3D00h
    int 21h
    jc notfound
    mov si,ax
    mov dx,di
    mov ah,3Ch
    xor cx,cx
    int 21h
    jc .src
    mov di,ax
.loop:
    mov bx,si
    mov ah,3Fh
    mov cx,1024
    mov dx,buffer
    int 21h
    jc .bad
    test ax,ax
    jz .done
    mov cx,ax
    mov bx,di
    mov ah,40h
    int 21h
    jc .bad
    cmp ax,cx
    je .loop
.bad:
    mov bp,failed
    jmp .both
.done:
    mov bp,copied
.both:
    mov bx,di
    mov ah,3Eh
    int 21h
    jnc @f
    mov bp,failed
@@: mov bx,si
    mov ah,3Eh
    int 21h
    mov dx,bp
    jmp print
.src:
    mov bx,si
    mov ah,3Eh
    int 21h
.fail:
    mov dx,failed
    jmp print

macro cmd name,addr {
    db name,0
    dw addr
}

commands:
    cmd "DIR",c_dir
    cmd "CLS",c_cls
    cmd "VER",c_ver
    cmd "ECHO",c_echo
    cmd "CD",c_cd
    cmd "DEL",c_del
    cmd "REN",c_ren
    cmd "RENAME",c_ren
    cmd "TYPE",c_type
    cmd "COPY",c_copy
    db 0

banner db 13,10,"MiniDOS shell loaded."
newline db 13,10,"$"
prompt db "A:\>$"
version db "MiniDOS v3.4",13,10,"$"
echoon db "ECHO is on",13,10,"$"
root db "A:\",13,10,"$"
files db " File(s)",13,10,"$"
nofile db "File not found",13,10,"$"
badcmd db "Bad command or file name",13,10,"$"
copied db "1 File(s) copied",13,10,"$"
failed db "Copy failed",13,10,"$"
all db "*.*",0

args rw 1
dta rb 44
fname rb 66
line rb 130
buffer rb 1024
rb 512
stktop:
