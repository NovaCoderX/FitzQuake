| What an Amiga software float program's float operations go through: libnix's
| stubs (from the disassembly of its libm060/libm.a), the jump tables of
| mathieeesingbas.library and mathieeedoubbas.library, and in them functions
| that use the FPU, as those libraries do where there is one.
	.text
	.globl __addsf3
__addsf3:
	move.l %a6,-(%sp)
	move.l SingBase,%a6
	move.l 8(%sp),%d0
	move.l 12(%sp),%d1
	jsr (-66,%a6)
	move.l (%sp)+,%a6
	rts
	.globl __adddf3
__adddf3:
	movem.l %d2-%d3/%a6,-(%sp)
	move.l DoubBase,%a6
	move.l 16(%sp),%d0
	move.l 20(%sp),%d1
	move.l 24(%sp),%d2
	move.l 28(%sp),%d3
	jsr (-66,%a6)
	movem.l (%sp)+,%d2-%d3/%a6
	rts
	.globl __subsf3
__subsf3:
	move.l %a6,-(%sp)
	move.l SingBase,%a6
	move.l 8(%sp),%d0
	move.l 12(%sp),%d1
	jsr (-72,%a6)
	move.l (%sp)+,%a6
	rts
	.globl __subdf3
__subdf3:
	movem.l %d2-%d3/%a6,-(%sp)
	move.l DoubBase,%a6
	move.l 16(%sp),%d0
	move.l 20(%sp),%d1
	move.l 24(%sp),%d2
	move.l 28(%sp),%d3
	jsr (-72,%a6)
	movem.l (%sp)+,%d2-%d3/%a6
	rts
	.globl __mulsf3
__mulsf3:
	move.l %a6,-(%sp)
	move.l SingBase,%a6
	move.l 8(%sp),%d0
	move.l 12(%sp),%d1
	jsr (-78,%a6)
	move.l (%sp)+,%a6
	rts
	.globl __muldf3
__muldf3:
	movem.l %d2-%d3/%a6,-(%sp)
	move.l DoubBase,%a6
	move.l 16(%sp),%d0
	move.l 20(%sp),%d1
	move.l 24(%sp),%d2
	move.l 28(%sp),%d3
	jsr (-78,%a6)
	movem.l (%sp)+,%d2-%d3/%a6
	rts
	.globl __divsf3
__divsf3:
	move.l %a6,-(%sp)
	move.l SingBase,%a6
	move.l 8(%sp),%d0
	move.l 12(%sp),%d1
	jsr (-84,%a6)
	move.l (%sp)+,%a6
	rts
	.globl __divdf3
__divdf3:
	movem.l %d2-%d3/%a6,-(%sp)
	move.l DoubBase,%a6
	move.l 16(%sp),%d0
	move.l 20(%sp),%d1
	move.l 24(%sp),%d2
	move.l 28(%sp),%d3
	jsr (-84,%a6)
	movem.l (%sp)+,%d2-%d3/%a6
	rts
| the libraries: jump table, then the function
ls_add:
	fmove.s %d0,%fp0
	fadd.s %d1,%fp0
	fmove.s %fp0,%d0
	rts
ls_sub:
	fmove.s %d0,%fp0
	fsub.s %d1,%fp0
	fmove.s %fp0,%d0
	rts
ls_mul:
	fmove.s %d0,%fp0
	fmul.s %d1,%fp0
	fmove.s %fp0,%d0
	rts
ls_div:
	fmove.s %d0,%fp0
	fdiv.s %d1,%fp0
	fmove.s %fp0,%d0
	rts
ld_add:
	move.l %d3,-(%sp)
	move.l %d2,-(%sp)
	move.l %d1,-(%sp)
	move.l %d0,-(%sp)
	fmove.d (%sp)+,%fp0
	fadd.d (%sp)+,%fp0
	fmove.d %fp0,-(%sp)
	move.l (%sp)+,%d0
	move.l (%sp)+,%d1
	rts
ld_sub:
	move.l %d3,-(%sp)
	move.l %d2,-(%sp)
	move.l %d1,-(%sp)
	move.l %d0,-(%sp)
	fmove.d (%sp)+,%fp0
	fsub.d (%sp)+,%fp0
	fmove.d %fp0,-(%sp)
	move.l (%sp)+,%d0
	move.l (%sp)+,%d1
	rts
ld_mul:
	move.l %d3,-(%sp)
	move.l %d2,-(%sp)
	move.l %d1,-(%sp)
	move.l %d0,-(%sp)
	fmove.d (%sp)+,%fp0
	fmul.d (%sp)+,%fp0
	fmove.d %fp0,-(%sp)
	move.l (%sp)+,%d0
	move.l (%sp)+,%d1
	rts
ld_div:
	move.l %d3,-(%sp)
	move.l %d2,-(%sp)
	move.l %d1,-(%sp)
	move.l %d0,-(%sp)
	fmove.d (%sp)+,%fp0
	fdiv.d (%sp)+,%fp0
	fmove.d %fp0,-(%sp)
	move.l (%sp)+,%d0
	move.l (%sp)+,%d1
	rts
	.balign 4
tabs:
	.word 0x4ef9
	.long ls_div
	.word 0x4ef9
	.long ls_mul
	.word 0x4ef9
	.long ls_sub
	.word 0x4ef9
	.long ls_add
	.space 60
SingLib:
	.balign 4
tabd:
	.word 0x4ef9
	.long ld_div
	.word 0x4ef9
	.long ld_mul
	.word 0x4ef9
	.long ld_sub
	.word 0x4ef9
	.long ld_add
	.space 60
DoubLib:
	.data
SingBase: .long SingLib
DoubBase: .long DoubLib
	.section .note.GNU-stack,"",%progbits
