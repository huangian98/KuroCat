.section .rodata
.global kurocat_shushu_skin
kurocat_shushu_skin:
    .incbin "鼠鼠.kurocat"
    .byte 0

.global kurocat_interstellar_skin
kurocat_interstellar_skin:
    .incbin "星际大使.kurocat"
    .byte 0

.global kurocat_snack_tilapia
kurocat_snack_tilapia:
    .incbin "tilapia.png"
.L_tilapia_end:
    .balign 4
.global kurocat_snack_tilapia_size
kurocat_snack_tilapia_size:
    .long .L_tilapia_end - kurocat_snack_tilapia

.global kurocat_snack_pork
kurocat_snack_pork:
    .incbin "braised-pork.png"
.L_pork_end:
    .balign 4
.global kurocat_snack_pork_size
kurocat_snack_pork_size:
    .long .L_pork_end - kurocat_snack_pork

.global kurocat_snack_clam
kurocat_snack_clam:
    .incbin "clam.png"
.L_clam_end:
    .balign 4
.global kurocat_snack_clam_size
kurocat_snack_clam_size:
    .long .L_clam_end - kurocat_snack_clam

.global kurocat_release_notes
kurocat_release_notes:
    .incbin "ReleaseNotes.md"
    .byte 0

.section .note.GNU-stack,"",%progbits
