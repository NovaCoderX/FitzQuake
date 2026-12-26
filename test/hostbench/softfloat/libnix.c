/*
 * The rest of an Amiga program's float routines: libnix's compares, written
 * after their disassembly, and the conversions of libgcc's fpgnulib.c, which
 * m68k-linux's libgcc has compiled for the FPU, returning in the wrong place.
 *
 * NovaMesa's src/amiga/softfloat.c comes first in the link and replaces the
 * single precision ones (-DNOVA_SOFTFLOAT, see build.sh); int to float and
 * back are here as the two nested calls through double that they are.
 */
typedef union { float f; int i; } fi;
typedef union { double d; unsigned u[2]; } di;      /* u[0] is the high word */
#define NI __attribute__((noinline))

NI int __cmpsf2(float a, float b)
{
	fi x, y; int p, q;
	x.f = a; y.f = b;
	p = x.i & 0x7fffffff; if (p > 0x7f800000) return 1;
	q = y.i & 0x7fffffff; if (q > 0x7f800000) return 1;
	if (x.i < 0) p = -p;
	if (y.i < 0) q = -q;
	if (p < q) return -1;
	return p > q;
}
NI int __gesf2(float a, float b) { return -__cmpsf2(b, a); }
int __ltsf2(float, float) __attribute__((alias("__cmpsf2")));
int __lesf2(float, float) __attribute__((alias("__cmpsf2")));
int __eqsf2(float, float) __attribute__((alias("__cmpsf2")));
int __nesf2(float, float) __attribute__((alias("__cmpsf2")));
int __gtsf2(float, float) __attribute__((alias("__gesf2")));

NI int __cmpdf2(double a, double b)
{
	di x, y; long long p, q; unsigned h;
	x.d = a; y.d = b;
	h = x.u[0] & 0x7fffffff; if (h > 0x7ff00000 || (h == 0x7ff00000 && x.u[1])) return 1;
	p = ((long long) h << 32) | x.u[1];
	h = y.u[0] & 0x7fffffff; if (h > 0x7ff00000 || (h == 0x7ff00000 && y.u[1])) return 1;
	q = ((long long) h << 32) | y.u[1];
	if ((int) x.u[0] < 0) p = -p;
	if ((int) y.u[0] < 0) q = -q;
	if (p < q) return -1;
	return p > q;
}
NI int __gedf2(double a, double b) { return -__cmpdf2(b, a); }
int __ltdf2(double, double) __attribute__((alias("__cmpdf2")));
int __ledf2(double, double) __attribute__((alias("__cmpdf2")));
int __eqdf2(double, double) __attribute__((alias("__cmpdf2")));
int __nedf2(double, double) __attribute__((alias("__cmpdf2")));
int __gtdf2(double, double) __attribute__((alias("__gedf2")));

NI double __floatunsidf(unsigned v)
{
	di r; int e = 31 + 1023;
	r.u[0] = r.u[1] = 0;
	if (!v) return r.d;
	while (!(v & 0x80000000u)) { v <<= 1; e--; }
	r.u[0] = ((unsigned) e << 20) | ((v & 0x7fffffff) >> 11);
	r.u[1] = v << 21;
	return r.d;
}
NI double __floatsidf(int v)
{
	di r;
	r.d = __floatunsidf(v < 0 ? 0u - (unsigned) v : (unsigned) v);
	if (v < 0) r.u[0] |= 0x80000000u;
	return r.d;
}
NI int __fixdfsi(double a)
{
	di x; int e; unsigned m;
	x.d = a;
	e = (int) ((x.u[0] >> 20) & 2047) - 1023;
	if (e < 0) return 0;
	if (e > 30) return (x.u[0] & 0x80000000u) ? (int) 0x80000000 : 0x7fffffff;
	m = 0x80000000u | ((x.u[0] & 0xfffff) << 11) | (x.u[1] >> 21);
	m >>= 31 - e;
	return (x.u[0] & 0x80000000u) ? -(int) m : (int) m;
}
NI double __extendsfdf2(float a)
{
	fi x; di r; unsigned u;
	x.f = a; u = x.i & 0x7fffffff;
	r.u[0] = x.i & 0x80000000u; r.u[1] = 0;
	if (u < 0x00800000) return r.d;                 /* denormals: nothing */
	r.u[0] |= (u >= 0x7f800000) ? 0x7ff00000u | ((u & 0x7fffff) >> 3) : (u >> 3) + (896u << 20);
	r.u[1] = u << 29;
	return r.d;
}
NI float __truncdfsf2(double a)
{
	di x; fi r; int e; unsigned m;
	x.d = a;
	e = (int) ((x.u[0] >> 20) & 2047) - 896;
	r.i = x.u[0] & 0x80000000u;
	if (e <= 0) return r.f;
	if (e >= 255) { r.i |= 0x7f800000; return r.f; }
	m = (((x.u[0] & 0xfffff) | 0x100000) << 10) | (x.u[1] >> 22) | ((x.u[1] & 0x3fffff) != 0);
	r.i |= ((unsigned) (e - 1) << 23) + ((m + 0x3f + ((m >> 7) & 1)) >> 7);
	return r.f;
}
float __floatsisf(int v) { return __truncdfsf2(__floatsidf(v)); }
float __floatunsisf(unsigned v) { return __truncdfsf2(__floatunsidf(v)); }
int __fixsfsi(float a) { return __fixdfsi(__extendsfdf2(a)); }
unsigned __fixunssfsi(float a) { return a >= 2147483648.0f ? (unsigned) (int) (a - 2147483648.0f) + 0x80000000u : (unsigned) (int) a; }
unsigned __fixunsdfsi(double a) { return a >= 2147483648.0 ? (unsigned) (int) (a - 2147483648.0) + 0x80000000u : (unsigned) (int) a; }
float __negsf2(float a) { fi x; x.f = a; x.i ^= 0x80000000; return x.f; }
double __negdf2(double a) { di x; x.d = a; x.u[0] ^= 0x80000000u; return x.d; }
