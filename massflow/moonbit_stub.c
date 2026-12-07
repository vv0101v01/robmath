/* MassFlow x MoonBit native stub
 * ------------------------------------------------------------------
 * MoonBit's native backend takes C sources through the package option
 * `"native-stub": [...]`. This translation unit is that bridge: MoonBit calls
 * `mf_stub_*`, and each of those `dlopen`s the solver shared objects on first
 * use and forwards to the tiny 11-symbol ABI in `massflow_ffi.c`.
 *
 * Why not link `libmassflow_ffi.so` directly? Because the wasm target of this
 * repo must keep compiling with no C toolchain at all: the C side only ever
 * exists for `--target native`, and it degrades to MF_UNAVAILABLE when the
 * solver libraries are absent.
 */
#include <dlfcn.h>
#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#define MF_SAT 10
#define MF_UNSAT 20
#define MF_UNKNOWN 0
#define MF_UNAVAILABLE (-1)
#define MF_ERROR (-2)

static void* g_lib = NULL;
static int g_tried = 0;

/* the 11-symbol ABI */
typedef int (*fn_caps)(void);
typedef int (*fn_z3_lower_n)(int, const int*, int, int, int*);
typedef int (*fn_z3_max)(int, const int*, int, int*);
typedef int (*fn_clarabel_qp)(int, const double*, double, double, double*);
typedef int (*fn_sym_eval)(const char*, int, const double*, double*);
typedef int (*fn_sym_diff)(const char*, const char*, int, const double*, char*, int, double*);
typedef int (*fn_boost)(const int32_t*, int, char*, int);
static int g_have_z3_n = 0;
static int g_have_z3_max = 0;
static int g_have_clarabel = 0;
static int g_have_sym = 0;
typedef int (*fn_cvc5_cap)(int, double, double, double*);
typedef int (*fn_highs_lp)(int, const double*, double, double, double*);
typedef int (*fn_kissat_pin)(int, int, const int*, const int*);
typedef void (*fn_set_kissat)(const char*);

typedef struct {
  fn_caps caps;
  fn_z3_lower_n z3_lower_n;
  fn_z3_max z3_max;
  fn_clarabel_qp clarabel_qp;
  fn_sym_eval sym_eval;
  fn_sym_diff sym_diff;
  fn_boost boost;
  fn_cvc5_cap cvc5_cap;
  fn_highs_lp highs_lp;
  fn_kissat_pin kissat_pin;
  fn_set_kissat set_kissat;
} mf_bridge;

static mf_bridge g_api;

static int mf_bridge_load(void) {
  if (g_tried) return g_lib != NULL;
  g_tried = 1;
  const char* cands[] = {
      "massflow/cffi/build/libmassflow_ffi.so",
      "cffi/build/libmassflow_ffi.so",
      "libmassflow_ffi.so",
      NULL,
  };
  for (int i = 0; cands[i]; ++i) {
    void* h = dlopen(cands[i], RTLD_NOW | RTLD_LOCAL);
    if (!h) continue;
    g_lib = h;
    *(void**)(&g_api.caps) = dlsym(h, "massflow_capabilities");
    *(void**)(&g_api.z3_lower_n) = dlsym(h, "mf_z3_mass_lower_n");
    g_have_z3_n = g_api.z3_lower_n != NULL;
    *(void**)(&g_api.z3_max) = dlsym(h, "mf_z3_mass_max");
    *(void**)(&g_api.clarabel_qp) = dlsym(h, "mf_clarabel_mass_qp");
    g_have_z3_max = g_api.z3_max != NULL;
    g_have_clarabel = g_api.clarabel_qp != NULL;
    *(void**)(&g_api.sym_eval) = dlsym(h, "mf_symengine_eval");
    *(void**)(&g_api.sym_diff) = dlsym(h, "mf_symengine_diff");
    *(void**)(&g_api.boost) = dlsym(h, "mf_boost_ratings");
    g_have_sym = g_api.sym_eval && g_api.sym_diff && g_api.boost;
    *(void**)(&g_api.cvc5_cap) = dlsym(h, "mf_cvc5_mass_cap");
    *(void**)(&g_api.highs_lp) = dlsym(h, "mf_highs_mass_lp");
    *(void**)(&g_api.kissat_pin) = dlsym(h, "mf_kissat_pin");
    *(void**)(&g_api.set_kissat) = dlsym(h, "massflow_set_kissat_path");
    if (!g_api.caps || !g_have_z3_n || !g_api.cvc5_cap || !g_api.highs_lp ||
        !g_api.kissat_pin) {
      dlclose(h);
      g_lib = NULL;
      return 0;
    }
    /* The kissat binary has no library form: point the FFI at a binary the
     * environment can override, defaulting to the vendored 4.0.4 build. */
    if (g_api.set_kissat) {
      const char* k = getenv("MASSFLOW_KISSAT");
      g_api.set_kissat(k && *k ? k : "/home/user/vendor/kissat/kissat-4.0.4-linux-amd64");
    }
    return 1;
  }
  return 0;
}

int mf_stub_capabilities(void) {
  if (!mf_bridge_load()) return 0;
  return g_api.caps();
}

int mf_stub_z3_mass_lower_n(int n, const uint8_t* lo_bytes, int total, int p,
                            uint8_t* out_bytes) {
  if (!mf_bridge_load() || !lo_bytes || !out_bytes) return MF_UNAVAILABLE;
  int lo[64];
  int nn = n > 64 ? 64 : n;
  memcpy(lo, lo_bytes, (size_t)nn * sizeof(int));
  int value = 0;
  int rc = g_api.z3_lower_n(nn, lo, total, p, &value);
  /* SAT 與 UNSAT 都附數值見證（UNSAT 的是代數下界） */
  if (rc == MF_SAT || rc == MF_UNSAT) memcpy(out_bytes, &value, sizeof(int));
  return rc;
}

int mf_stub_cvc5_cap(int n, double m_min, double t, uint8_t* out_bytes) {
  if (!mf_bridge_load() || !out_bytes) return MF_UNAVAILABLE;
  double v = 0.0;
  int rc = g_api.cvc5_cap(n, m_min, t, &v);
  /* SAT 與 UNSAT 都附數值見證（UNSAT 的是可達上限） */
  if (rc == MF_SAT || rc == MF_UNSAT) memcpy(out_bytes, &v, sizeof(double));
  return rc;
}

int mf_stub_highs_lp(int n, const uint8_t* cost_bytes, double m_min, double cap,
                     uint8_t* out_bytes) {
  if (!mf_bridge_load() || !cost_bytes || !out_bytes) return MF_UNAVAILABLE;
  double cost[64];
  int nn = n > 64 ? 64 : n;
  memcpy(cost, cost_bytes, (size_t)nn * sizeof(double));
  double v = 0.0;
  int rc = g_api.highs_lp(nn, cost, m_min, cap, &v);
  if (rc == MF_SAT || rc == MF_UNSAT) memcpy(out_bytes, &v, sizeof(double));
  return rc;
}

int mf_stub_z3_mass_max(int n, const uint8_t* lo_bytes, int total, uint8_t* out_bytes) {
  if (!mf_bridge_load() || !g_have_z3_max || !lo_bytes || !out_bytes)
    return MF_UNAVAILABLE;
  int lo[64];
  int nn = n > 64 ? 64 : n;
  memcpy(lo, lo_bytes, (size_t)nn * sizeof(int));
  int value = 0;
  int rc = g_api.z3_max(nn, lo, total, &value);
  if (rc == MF_SAT) memcpy(out_bytes, &value, sizeof(int));
  return rc;
}

int mf_stub_clarabel_qp(int n, const uint8_t* cost_bytes, double m_min,
                        double cap, uint8_t* out_bytes) {
  if (!mf_bridge_load() || !g_have_clarabel || !cost_bytes || !out_bytes)
    return MF_UNAVAILABLE;
  double cost[64];
  int nn = n > 64 ? 64 : n;
  memcpy(cost, cost_bytes, (size_t)nn * sizeof(double));
  double v = 0.0;
  int rc = g_api.clarabel_qp(nn, cost, m_min, cap, &v);
  if (rc == MF_SAT || rc == MF_UNSAT) memcpy(out_bytes, &v, sizeof(double));
  return rc;
}

int mf_stub_kissat_guard(int n, const uint8_t* target_bytes, int D) {
  if (!mf_bridge_load() || !target_bytes) return MF_UNAVAILABLE;
  int target[64];
  int nn = n > 64 ? 64 : n;
  memcpy(target, target_bytes, (size_t)nn * sizeof(int));
  return g_api.kissat_pin(nn, D, target, NULL);
}

/* --- SymEngine / Boost: MoonBit Strings arrive as UTF-8 bytes + length --- */
static int mf_copy_cstr(const uint8_t* src, int len, char* dst, int cap) {
  if (!src || !dst || cap <= 1 || len < 0) return -1;
  if (len > cap - 1) len = cap - 1;
  memcpy(dst, src, (size_t)len);
  dst[len] = 0;
  return len;
}

int mf_stub_sym_eval(const uint8_t* expr, int expr_len, int nvars,
                     const uint8_t* x_bytes, uint8_t* out_bytes) {
  if (!mf_bridge_load() || !g_have_sym) return MF_UNAVAILABLE;
  if (!expr || !x_bytes || !out_bytes) return MF_ERROR;
  char buf[512];
  if (mf_copy_cstr(expr, expr_len, buf, (int)sizeof(buf)) < 0) return MF_ERROR;
  double x[32];
  int nn = nvars > 32 ? 32 : nvars;
  memcpy(x, x_bytes, (size_t)nn * sizeof(double));
  double v = 0.0;
  int rc = g_api.sym_eval(buf, nn, x, &v);
  if (rc == MF_SAT) memcpy(out_bytes, &v, sizeof(double));
  return rc;
}

int mf_stub_sym_diff(const uint8_t* expr, int expr_len, const uint8_t* var,
                     int var_len, int nvars, const uint8_t* x_bytes,
                     uint8_t* dbytes, int dlen, uint8_t* out_bytes) {
  if (!mf_bridge_load() || !g_have_sym) return MF_UNAVAILABLE;
  if (!expr || !var || !x_bytes || !dbytes || !out_bytes) return MF_ERROR;
  char ebuf[512], vbuf[64];
  if (mf_copy_cstr(expr, expr_len, ebuf, (int)sizeof(ebuf)) < 0) return MF_ERROR;
  if (mf_copy_cstr(var, var_len, vbuf, (int)sizeof(vbuf)) < 0) return MF_ERROR;
  double x[32];
  int nn = nvars > 32 ? 32 : nvars;
  memcpy(x, x_bytes, (size_t)nn * sizeof(double));
  char dbuf[512];
  double v = 0.0;
  int rc = g_api.sym_diff(ebuf, vbuf, nn, x, dbuf, (int)sizeof(dbuf), &v);
  if (rc == MF_SAT) {
    memcpy(out_bytes, &v, sizeof(double));
    int n = 0;
    while (dbuf[n] && n < dlen) n++;
    memcpy(dbytes, dbuf, (size_t)n);
    if (n < dlen) memset(dbytes + n, 0, (size_t)(dlen - n));
  }
  return rc;
}

int mf_stub_boost_sum(const uint8_t* xs_bytes, int n, uint8_t* text,
                      int text_len) {
  if (!mf_bridge_load() || !g_have_sym) return MF_UNAVAILABLE;
  if (!xs_bytes || !text || text_len <= 0) return MF_ERROR;
  int32_t xs[64];
  int nn = n > 64 ? 64 : n;
  memcpy(xs, xs_bytes, (size_t)nn * sizeof(int32_t));
  char buf[256];
  int rc = g_api.boost(xs, nn, buf, (int)sizeof(buf));
  if (rc == MF_SAT) {
    int k = 0;
    while (buf[k] && k < text_len) k++;
    memcpy(text, buf, (size_t)k);
    if (k < text_len) memset(text + k, 0, (size_t)(text_len - k));
  }
  return rc;
}
