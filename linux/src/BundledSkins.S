.section .rodata
.global kurocat_shushu_skin
kurocat_shushu_skin:
    .incbin "鼠鼠.kurocat"
    .byte 0

.global kurocat_interstellar_skin
kurocat_interstellar_skin:
    .incbin "星际大使.kurocat"
    .byte 0

.section .note.GNU-stack,"",%progbits
