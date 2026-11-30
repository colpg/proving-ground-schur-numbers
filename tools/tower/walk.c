/* walk.c  -  a local search for colourings of 1 … n in which no colour holds x, y and x + y.

   walk START_FILE K OUT_FILE [--iters I] [--seed S] [--tenure T] [--noise P] [--up Q] [--temp T] [--weak] [--mirror] [--report E] [--fix X]...

   START_FILE holds a colouring of 1 … n: one character for each number (0-9 then a-z), line breaks ignored.
   K is the number of colours allowed (the start may use fewer). The search moves one number at a time to
   another colour: it picks a number that is in a sum of one colour, and gives it the colour in which it would be
   in the fewest such sums, with a short memory of recent moves so that it does not move straight back, and now
   and then (with chance P) a random colour. When every other colour would put it in more sums than it is in, it
   stays, but with chance Q it takes the least bad one; with --temp T the chance is exp(-d / T) for a move that
   puts it in d more sums, so that small steps uphill are common and large ones rare. It stops when no colour holds a sum (exit 0, the colouring written to OUT_FILE) or
   after I moves (exit 1, the best colouring seen written to OUT_FILE.best).

   With --weak a sum x + x = 2x does not count: only sums of two different numbers.
   A number named with --fix keeps the colour it has in START_FILE: the search never moves it.
   With --mirror the numbers x and n + 1 - x always move together and keep one colour (START_FILE must have it
   so). A colouring like that with no sum in one colour has none around the circle of length n + 1 either, which
   is what the next level of a tower needs of the level below.

   The cost is the number of triples (x, y, x + y), x <= y, in one colour. Each colour is kept as a row of bits and
   as the same row reversed, so that "how many sums would this number be in" is two shifted ANDs and a count.

   The colouring this program writes is NOT trusted: the caller checks it again with other code.  */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <math.h>

typedef uint64_t u64;
static int n, K, W, weak = 0, mirror = 0;
static long L;                       /* the highest bit index of a row: reversed row has bit j = row bit L - j */
static u64 **B, **RB;
static unsigned char *col, *frozen;
static int *conf, *where, *list, nlist = 0;
static long cost = 0;
static u64 rng_s[2];

static u64 rnd(void) {               /* xorshift128+ */
    u64 a = rng_s[0], b = rng_s[1]; rng_s[0] = b; a ^= a << 23; rng_s[1] = a ^ b ^ (a >> 17) ^ (b >> 26); return rng_s[1] + b;
}
static inline int getbit(const u64 *r, long i) { return (i < 0 || i > L) ? 0 : (int)((r[i >> 6] >> (i & 63)) & 1); }
static inline void flip(u64 *r, long i) { r[i >> 6] ^= (u64)1 << (i & 63); }
/* word i of (r >> s) */
static inline u64 shr_word(const u64 *r, long s, int i) {
    long ws = s >> 6; int bs = (int)(s & 63); long j = i + ws;
    if (j >= W) return 0;
    u64 lo = r[j] >> bs;
    if (bs && j + 1 < W) lo |= r[j + 1] << (64 - bs);
    return lo;
}
static void bump(int x, int d) {
    int before = conf[x]; conf[x] += d;
    if (before == 0 && conf[x] > 0) { where[x] = nlist; list[nlist++] = x; }
    else if (before > 0 && conf[x] == 0) { int last = list[--nlist]; list[where[x]] = last; where[last] = where[x]; where[x] = -1; }
}
/* the sums x would be in with colour c, x itself taken as not in the row; when d != 0 the partners' counts move by d */
static long sums(int x, int c, int d) {
    const u64 *b = B[c], *rb = RB[c]; long t = 0;
    /* x as an addend: y in the row, y != x, x + y in the row */
    for (int i = 0; i < W; i++) {
        u64 m = b[i] & shr_word(b, x, i);
        if ((x >> 6) == i) m &= ~((u64)1 << (x & 63));
        if (!m) continue;
        t += __builtin_popcountll(m);
        if (d) while (m) { int y = (i << 6) + __builtin_ctzll(m); m &= m - 1; bump(y, d); bump(x + y, d); bump(x, d); }
    }
    if (!weak && 2 * x <= n && getbit(b, 2 * x)) { t++; if (d) { bump(x, d); bump(2 * x, d); } }
    /* x as the sum: a and x - a in the row, counted once for each pair */
    long ordered = 0; int half = 0;
    for (int i = 0; i < W; i++) {
        u64 m = b[i] & shr_word(rb, L - x, i);
        if (!m) continue;
        ordered += __builtin_popcountll(m);
        if (d) while (m) { int a = (i << 6) + __builtin_ctzll(m); m &= m - 1; int o = x - a;
            if (a < o) { bump(a, d); bump(o, d); bump(x, d); } }
    }
    if (!(x & 1) && getbit(b, x / 2)) half = 1;
    if (weak) t += (ordered - half) / 2;
    else { t += (ordered + half) / 2; if (half && d) { bump(x / 2, d); bump(x, d); } }
    return t;
}
static void take_out(int x) { int c = col[x]; flip(B[c], x); flip(RB[c], L - x); cost -= sums(x, c, -1); }
static void put_in(int x, int c) { cost += sums(x, c, +1); flip(B[c], x); flip(RB[c], L - x); col[x] = (unsigned char)c; }

int main(int argc, char **argv) {
    if (argc < 4) { fprintf(stderr, "usage: walk START_FILE K OUT_FILE [--iters I] [--seed S] [--tenure T] [--noise P] [--up Q] [--weak] [--report E]\n"); return 2; }
    long iters = 10000000, report = 0; u64 seed = 1; int tenure = 10; double noise = 0.0, up = 0.002, temp = 0.0;
    for (int i = 4; i < argc; i++) {
        if (!strcmp(argv[i], "--iters")) iters = atol(argv[++i]);
        else if (!strcmp(argv[i], "--seed")) seed = strtoull(argv[++i], 0, 10);
        else if (!strcmp(argv[i], "--tenure")) tenure = atoi(argv[++i]);
        else if (!strcmp(argv[i], "--noise")) noise = atof(argv[++i]);
        else if (!strcmp(argv[i], "--up")) up = atof(argv[++i]);
        else if (!strcmp(argv[i], "--temp")) temp = atof(argv[++i]);
        else if (!strcmp(argv[i], "--weak")) weak = 1;
        else if (!strcmp(argv[i], "--mirror")) mirror = 1;
        else if (!strcmp(argv[i], "--report")) report = atol(argv[++i]);
        else if (!strcmp(argv[i], "--fix")) ++i;
        else { fprintf(stderr, "unknown argument %s\n", argv[i]); return 2; }
    }
    K = atoi(argv[2]);
    FILE *f = fopen(argv[1], "r"); if (!f) { perror(argv[1]); return 2; }
    size_t cap = 1 << 20, len = 0; char *buf = malloc(cap); int ch;
    while ((ch = fgetc(f)) != EOF) { if (ch == '\n' || ch == ' ' || ch == '\r') continue; if (len + 1 >= cap) buf = realloc(buf, cap *= 2); buf[len++] = (char)ch; }
    fclose(f); n = (int)len;
    W = (n + 2) / 64 + 2; L = (long)W * 64 - 1;
    B = malloc(sizeof(u64 *) * K); RB = malloc(sizeof(u64 *) * K);
    for (int c = 0; c < K; c++) { B[c] = calloc(W + 1, sizeof(u64)); RB[c] = calloc(W + 1, sizeof(u64)); }
    col = calloc(n + 2, 1); conf = calloc(2 * n + 4, sizeof(int)); where = malloc(sizeof(int) * (2 * n + 4)); list = malloc(sizeof(int) * (2 * n + 4));
    for (int i = 0; i < 2 * n + 4; i++) where[i] = -1;
    rng_s[0] = seed * 0x9E3779B97F4A7C15ULL + 1; rng_s[1] = seed ^ 0xD1B54A32D192ED03ULL; for (int i = 0; i < 20; i++) rnd();
    for (int x = 1; x <= n; x++) {
        char d = buf[x - 1]; int c = (d >= '0' && d <= '9') ? d - '0' : (d >= 'a' && d <= 'z') ? d - 'a' + 10 : -1;
        if (c < 0 || c >= K) { fprintf(stderr, "number %d has a colour outside 0 … %d\n", x, K - 1); return 2; }
        put_in(x, c);
    }
    long *tabu = calloc((size_t)(n + 2) * K, sizeof(long));
    if (mirror) for (int x = 1; x <= n; x++) if (col[x] != col[n + 1 - x] && (3L * x) % (n + 1) != 0) { fprintf(stderr, "--mirror: %d and %d have different colours in the start\n", x, n + 1 - x); return 2; }
    frozen = calloc(2 * n + 4, 1);
    for (int i = 4; i < argc; i++) if (!strcmp(argv[i], "--fix")) { int x = atoi(argv[++i]); if (x < 1 || x > n) { fprintf(stderr, "--fix %d is outside 1 … %d\n", x, n); return 2; } frozen[x] = 1; }
    unsigned char *best = malloc(n + 2); memcpy(best, col, n + 2); long best_cost = cost;
    fprintf(stderr, "start: %d numbers, %d colours, %ld sums in one colour, %d numbers in such a sum\n", n, K, cost, nlist);
    long it = 0, stuck = 0;
    for (; it < iters && cost > 0; it++) {
        int x = list[rnd() % (u64)nlist];
        if (frozen[x]) { it--; if (++stuck > 100000000L) break; continue; }
        int cur = col[x]; long here = conf[x];
        /* the mirror image, moved with x; when 3 divides n + 1 the two numbers (n+1)/3 and 2(n+1)/3 are left untied,
           because with one colour they would be a sum themselves */
        int x2 = (mirror && n + 1 - x != x && (3L * x) % (n + 1) != 0) ? n + 1 - x : 0;
        if (x2 && frozen[x2]) { it--; if (++stuck > 100000000L) break; continue; }
        long before = cost;
        take_out(x); if (x2) take_out(x2);
        if (x2) here = before - cost;                                  /* the sums the pair was in */
        int pick = -1; long pick_v = 0; int ties = 0;
        if ((double)(rnd() >> 11) / 9007199254740992.0 < noise) { do pick = (int)(rnd() % (u64)K); while (pick == cur && K > 1); }
        else {
            for (int c = 0; c < K; c++) {
                if (c == cur) continue;
                long v = sums(x, c, 0);
                if (x2) { flip(B[c], x); flip(RB[c], L - x); v += sums(x2, c, 0); flip(B[c], x); flip(RB[c], L - x); }
                if (tabu[(long)x * K + c] > it && !(cost + v < best_cost)) continue;
                if (pick < 0 || v < pick_v) { pick = c; pick_v = v; ties = 1; }
                else if (v == pick_v && (rnd() % (u64)(++ties)) == 0) pick = c;
            }
            if (pick < 0) pick = cur;                 /* every other colour is barred for now: stay */
            else if (pick_v > here) {                 /* worse than staying: stay, but for a chance */
                double chance = temp > 0 ? exp(-(double)(pick_v - here) / temp) : up;
                if (!((double)(rnd() >> 11) / 9007199254740992.0 < chance)) pick = cur;
            }
        }
        put_in(x, pick); if (x2) put_in(x2, pick);
        if (pick != cur) tabu[(long)x * K + cur] = it + tenure + (long)(rnd() % (u64)(tenure + 1));
        if (cost < best_cost) { best_cost = cost; memcpy(best, col, n + 2); }
        if (report && (it + 1) % report == 0) fprintf(stderr, "after %ld moves: %ld sums now, %ld at best, %d numbers in a sum\n", it + 1, cost, best_cost, nlist);
    }
    static const char *DG = "0123456789abcdefghijklmnopqrstuvwxyz";
    char name[4096]; snprintf(name, sizeof name, "%s%s", argv[3], cost == 0 ? "" : ".best");
    FILE *o = fopen(name, "w"); if (!o) { perror(name); return 2; }
    const unsigned char *w = cost == 0 ? col : best;
    for (int x = 1; x <= n; x++) fputc(DG[w[x]], o);
    fputc('\n', o); fclose(o);
    printf("%s after %ld moves: %ld sums in one colour at best, %d numbers, %d colours, seed %llu\n", cost == 0 ? "FOUND" : "NOT FOUND", it, cost == 0 ? 0 : best_cost, n, K, (unsigned long long)seed);
    return cost == 0 ? 0 : 1;
}
