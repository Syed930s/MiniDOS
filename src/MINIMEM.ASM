use16
org 100h

    int 12h
    mov si,ax
    mov ah,88h
    int 15h
    jnc @f
    xor ax,ax
@@: mov bp,ax
    mov di,cs
    add di,63
    shr di,6
    mov dx,conv
    mov ax,si
    call line
    mov dx,extd
    mov ax,bp
    call line
    mov dx,osuse
    mov ax,di
    call line
    mov dx,free
    mov ax,si
    sub ax,di
    call line
    mov dx,total
    mov ax,si
    add ax,bp
    call line
    ret

line:
    push ax
    mov ah,9
    int 21h
    pop ax
    mov bx,10
    xor cx,cx
@@: xor dx,dx
    div bx
    push dx
    inc cx
    test ax,ax
    jnz @b
@@: pop dx
    add dl,'0'
    mov ah,2
    int 21h
    loop @b
    mov dx,unit
    mov ah,9
    int 21h
    ret

conv db "Conventional Memory: $"
extd db "Extended Memory:     $"
osuse db "OS Memory Usage:     $"
free db "Free Conventional:   $"
total db "Total Memory:        $"
unit db " KB",13,10,"$"
