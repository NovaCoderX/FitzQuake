| Calls from software float code (doubles returned in d0:d1, floats in d0) into
| glibc's libm, which returns in fp0.  Arguments are on the stack either way.
| Linked with --wrap, see build.sh.
	.text
	.globl __wrap_atan
	.type __wrap_atan,@function
__wrap_atan:
	move.l 8(%sp),-(%sp)
	move.l 8(%sp),-(%sp)
	jsr __real_atan
	lea 8(%sp),%sp
	fmove.d %fp0,-(%sp)
	move.l (%sp)+,%d0
	move.l (%sp)+,%d1
	rts
	.globl __wrap_cos
	.type __wrap_cos,@function
__wrap_cos:
	move.l 8(%sp),-(%sp)
	move.l 8(%sp),-(%sp)
	jsr __real_cos
	lea 8(%sp),%sp
	fmove.d %fp0,-(%sp)
	move.l (%sp)+,%d0
	move.l (%sp)+,%d1
	rts
	.globl __wrap_exp
	.type __wrap_exp,@function
__wrap_exp:
	move.l 8(%sp),-(%sp)
	move.l 8(%sp),-(%sp)
	jsr __real_exp
	lea 8(%sp),%sp
	fmove.d %fp0,-(%sp)
	move.l (%sp)+,%d0
	move.l (%sp)+,%d1
	rts
	.globl __wrap_floor
	.type __wrap_floor,@function
__wrap_floor:
	move.l 8(%sp),-(%sp)
	move.l 8(%sp),-(%sp)
	jsr __real_floor
	lea 8(%sp),%sp
	fmove.d %fp0,-(%sp)
	move.l (%sp)+,%d0
	move.l (%sp)+,%d1
	rts
	.globl __wrap_log
	.type __wrap_log,@function
__wrap_log:
	move.l 8(%sp),-(%sp)
	move.l 8(%sp),-(%sp)
	jsr __real_log
	lea 8(%sp),%sp
	fmove.d %fp0,-(%sp)
	move.l (%sp)+,%d0
	move.l (%sp)+,%d1
	rts
	.globl __wrap_sin
	.type __wrap_sin,@function
__wrap_sin:
	move.l 8(%sp),-(%sp)
	move.l 8(%sp),-(%sp)
	jsr __real_sin
	lea 8(%sp),%sp
	fmove.d %fp0,-(%sp)
	move.l (%sp)+,%d0
	move.l (%sp)+,%d1
	rts
	.globl __wrap_sqrt
	.type __wrap_sqrt,@function
__wrap_sqrt:
	move.l 8(%sp),-(%sp)
	move.l 8(%sp),-(%sp)
	jsr __real_sqrt
	lea 8(%sp),%sp
	fmove.d %fp0,-(%sp)
	move.l (%sp)+,%d0
	move.l (%sp)+,%d1
	rts
	.globl __wrap_tan
	.type __wrap_tan,@function
__wrap_tan:
	move.l 8(%sp),-(%sp)
	move.l 8(%sp),-(%sp)
	jsr __real_tan
	lea 8(%sp),%sp
	fmove.d %fp0,-(%sp)
	move.l (%sp)+,%d0
	move.l (%sp)+,%d1
	rts
	.globl __wrap_atan2
	.type __wrap_atan2,@function
__wrap_atan2:
	move.l 16(%sp),-(%sp)
	move.l 16(%sp),-(%sp)
	move.l 16(%sp),-(%sp)
	move.l 16(%sp),-(%sp)
	jsr __real_atan2
	lea 16(%sp),%sp
	fmove.d %fp0,-(%sp)
	move.l (%sp)+,%d0
	move.l (%sp)+,%d1
	rts
	.globl __wrap_pow
	.type __wrap_pow,@function
__wrap_pow:
	move.l 16(%sp),-(%sp)
	move.l 16(%sp),-(%sp)
	move.l 16(%sp),-(%sp)
	move.l 16(%sp),-(%sp)
	jsr __real_pow
	lea 16(%sp),%sp
	fmove.d %fp0,-(%sp)
	move.l (%sp)+,%d0
	move.l (%sp)+,%d1
	rts
	.globl __wrap_frexp
	.type __wrap_frexp,@function
__wrap_frexp:
	move.l 12(%sp),-(%sp)
	move.l 12(%sp),-(%sp)
	move.l 12(%sp),-(%sp)
	jsr __real_frexp
	lea 12(%sp),%sp
	fmove.d %fp0,-(%sp)
	move.l (%sp)+,%d0
	move.l (%sp)+,%d1
	rts
	.globl __wrap_strtod
	.type __wrap_strtod,@function
__wrap_strtod:
	move.l 8(%sp),-(%sp)
	move.l 8(%sp),-(%sp)
	jsr __real_strtod
	lea 8(%sp),%sp
	fmove.d %fp0,-(%sp)
	move.l (%sp)+,%d0
	move.l (%sp)+,%d1
	rts
	.globl __wrap_floorf
	.type __wrap_floorf,@function
__wrap_floorf:
	move.l 4(%sp),-(%sp)
	jsr __real_floorf
	lea 4(%sp),%sp
	fmove.s %fp0,%d0
	rts
	.globl __wrap_ceilf
	.type __wrap_ceilf,@function
__wrap_ceilf:
	move.l 4(%sp),-(%sp)
	jsr __real_ceilf
	lea 4(%sp),%sp
	fmove.s %fp0,%d0
	rts
	.globl __wrap_sqrtf
__wrap_sqrtf:
	move.l 4(%sp),-(%sp)
	jsr __real_sqrtf
	addq.l #4,%sp
	fmove.s %fp0,%d0
	rts
	.globl __wrap_fmax
__wrap_fmax:
	move.l 16(%sp),-(%sp)
	move.l 16(%sp),-(%sp)
	move.l 16(%sp),-(%sp)
	move.l 16(%sp),-(%sp)
	jsr __real_fmax
	lea 16(%sp),%sp
	fmove.d %fp0,-(%sp)
	move.l (%sp)+,%d0
	move.l (%sp)+,%d1
	rts
	.globl __wrap_fmin
__wrap_fmin:
	move.l 16(%sp),-(%sp)
	move.l 16(%sp),-(%sp)
	move.l 16(%sp),-(%sp)
	move.l 16(%sp),-(%sp)
	jsr __real_fmin
	lea 16(%sp),%sp
	fmove.d %fp0,-(%sp)
	move.l (%sp)+,%d0
	move.l (%sp)+,%d1
	rts
	.section .note.GNU-stack,"",%progbits
