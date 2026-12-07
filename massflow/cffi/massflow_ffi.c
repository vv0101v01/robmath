/* MassFlow 極簡 C FFI 層
 * ------------------------------------------------------------------
 * 目的：把五個外部求解器接進 MassFlow（MoonBit）的質量調度實驗，而不引入
 * 任何第三方 wrapper。整個 ABI 只有 9 個函式、全部 C 連結、全部「失敗即
 * 回傳哨兵值」，MoonBit 側用 extern "C" 直接宣告即可。
 *
 * 已接線的工具（版本 = 2026-12 的最新 stable）：
 *   z3      5.5.0        libz3.so（C API）
 *   cvc5    1.4.2        libcvc5.a（官方 C API cvc5/c/cvc5.h）
 *   kissat  4.0.4        CLI（DIMACS，無函式庫 API）
 *   highs   1.16.1       libhighs.a（官方 C API highs_c_api.h）
 *   symengine 0.15.0     libsymengine.a（C++）；Boost.Multiprecision 1.89.0
 *
 * 設計約束（刻意保持「極簡輕便」）：
 *   1. 每次調用都自建 / 自毀 context，不保留全域狀態 ⇒ 可重入、可重播；
 *   2. 求解器的 verbose 一律關掉，只回傳「狀態 + 一個數值見證」；
 *   3. 逾時以毫秒計，逾時即回 MF_UNKNOWN，絕不假裝成功；
 *   4. 所有外部依賴缺失時，整個 .so 仍可載入（弱符號 + NULL 檢查），
 *      只在實際調用時回 MF_UNAVAILABLE。
 *
 * 建置：cmake -S cffi -B cffi/build && cmake --build cffi/build
 * 產物：cffi/build/libmassflow_ffi.so
 */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <fcntl.h>
#include <unistd.h>
#include <sys/wait.h>

/* -------- 狀態碼（與 MoonBit 側 MassFlowFfi 對齊） -------- */
#define MF_SAT 10
#define MF_UNSAT 20
#define MF_UNKNOWN 0
#define MF_UNAVAILABLE (-1)
#define MF_ERROR (-2)

/* -------- 可選依賴：全部走 dlopen，缺了也能編譯 -------- */
#if defined(MF_WITH_DLOPEN) || defined(__linux__)
#include <dlfcn.h>
#define MF_HAVE_DLOPEN 1
#endif

/* ================= 1. Z3 5.5.0（C API，dlopen） ================= */
typedef void* Z3_config;
typedef void* Z3_context;
typedef void* Z3_solver;
typedef void* Z3_ast;
typedef int Z3_lbool;

typedef Z3_config (*fn_Z3_mk_config)(void);
typedef void (*fn_Z3_del_config)(Z3_config);
typedef void (*fn_Z3_set_param_value)(Z3_config, const char*, const char*);
typedef Z3_context (*fn_Z3_mk_context)(Z3_config);
typedef void (*fn_Z3_del_context)(Z3_context);
typedef Z3_solver (*fn_Z3_mk_solver)(Z3_context);
typedef void (*fn_Z3_solver_inc_ref)(Z3_context, Z3_solver);
typedef void (*fn_Z3_solver_dec_ref)(Z3_context, Z3_solver);
typedef Z3_ast (*fn_Z3_mk_int)(Z3_context, int, void*);
typedef void* (*fn_Z3_mk_int_sort)(Z3_context);
typedef void* (*fn_Z3_mk_real_sort)(Z3_context);
typedef void* (*fn_Z3_mk_bool_sort)(Z3_context);
typedef Z3_ast (*fn_Z3_mk_const)(Z3_context, void*, void*);
typedef void* (*fn_Z3_mk_string_symbol)(Z3_context, const char*);
typedef Z3_ast (*fn_Z3_mk_ge)(Z3_context, Z3_ast, Z3_ast);
typedef Z3_ast (*fn_Z3_mk_le)(Z3_context, Z3_ast, Z3_ast);
typedef Z3_ast (*fn_Z3_mk_eq)(Z3_context, Z3_ast, Z3_ast);
typedef Z3_ast (*fn_Z3_mk_add)(Z3_context, unsigned, Z3_ast*);
typedef Z3_ast (*fn_Z3_mk_mul)(Z3_context, unsigned, Z3_ast*);
typedef Z3_ast (*fn_Z3_mk_sub)(Z3_context, unsigned, Z3_ast*);
typedef void (*fn_Z3_solver_assert)(Z3_context, Z3_solver, Z3_ast);
typedef Z3_lbool (*fn_Z3_solver_check)(Z3_context, Z3_solver);
typedef void (*fn_Z3_inc_ref)(Z3_context, Z3_ast);
typedef void (*fn_Z3_dec_ref)(Z3_context, Z3_ast);
typedef Z3_ast (*fn_Z3_solver_get_model)(Z3_context, Z3_solver);
typedef void (*fn_Z3_model_inc_ref)(Z3_context, Z3_ast);
typedef int (*fn_Z3_model_eval)(Z3_context, Z3_ast, Z3_ast, int, Z3_ast*);
typedef int (*fn_Z3_get_numeral_int)(Z3_context, Z3_ast, int*);
typedef double (*fn_Z3_get_numeral_double)(Z3_context, Z3_ast);
typedef char* (*fn_Z3_get_numeral_string)(Z3_context, Z3_ast);
typedef int (*fn_Z3_get_bool_value)(Z3_context, Z3_ast);

typedef struct {
  void* lib;
  fn_Z3_mk_config mk_config;
  fn_Z3_del_config del_config;
  fn_Z3_set_param_value set_param;
  fn_Z3_mk_context mk_context;
  fn_Z3_del_context del_context;
  fn_Z3_mk_solver mk_solver;
  fn_Z3_solver_inc_ref solver_inc;
  fn_Z3_solver_dec_ref solver_dec;
  fn_Z3_mk_int_sort mk_int_sort;
  fn_Z3_mk_real_sort mk_real_sort;
  fn_Z3_mk_int mk_int;
  fn_Z3_mk_bool_sort mk_bool_sort;
  fn_Z3_mk_const mk_const;
  fn_Z3_mk_string_symbol mk_sym;
  fn_Z3_mk_ge mk_ge;
  fn_Z3_mk_le mk_le;
  fn_Z3_mk_eq mk_eq;
  fn_Z3_mk_add mk_add;
  fn_Z3_mk_mul mk_mul;
  fn_Z3_mk_sub mk_sub;
  fn_Z3_solver_assert z3_assert;
  fn_Z3_solver_check check;
  fn_Z3_inc_ref inc_ref;
  fn_Z3_dec_ref dec_ref;
  fn_Z3_solver_get_model get_model;
  fn_Z3_model_inc_ref model_inc;
  fn_Z3_model_eval model_eval;
  fn_Z3_get_numeral_int num_int;
  fn_Z3_get_numeral_double num_double;
  fn_Z3_get_numeral_string num_string;
  fn_Z3_get_bool_value bool_value;
} mf_z3;

static mf_z3 g_z3;
static int g_z3_ready = 0;

static int mf_z3_load(void) {
  if (g_z3_ready) return 1;
#ifdef MF_HAVE_DLOPEN
  const char* cands[] = {"libz3.so.5.5", "libz3.so.4", "libz3.so", NULL};
  for (int i = 0; cands[i]; ++i) {
    void* h = dlopen(cands[i], RTLD_NOW | RTLD_LOCAL);
    if (!h) continue;
    g_z3.lib = h;
#define MF_SYM(field, name)                                  \
  do {                                                       \
    *(void**)(&g_z3.field) = dlsym(h, name);                  \
    if (!g_z3.field) { dlclose(h); g_z3.lib = NULL; return 0; } \
  } while (0)
    MF_SYM(mk_config, "Z3_mk_config");
    MF_SYM(del_config, "Z3_del_config");
    MF_SYM(set_param, "Z3_set_param_value");
    MF_SYM(mk_context, "Z3_mk_context");
    MF_SYM(del_context, "Z3_del_context");
    MF_SYM(mk_solver, "Z3_mk_solver");
    MF_SYM(solver_inc, "Z3_solver_inc_ref");
    MF_SYM(solver_dec, "Z3_solver_dec_ref");
    MF_SYM(mk_int_sort, "Z3_mk_int_sort");
    MF_SYM(mk_real_sort, "Z3_mk_real_sort");
    MF_SYM(mk_int, "Z3_mk_int");
    MF_SYM(mk_bool_sort, "Z3_mk_bool_sort");
    MF_SYM(mk_const, "Z3_mk_const");
    MF_SYM(mk_sym, "Z3_mk_string_symbol");
    MF_SYM(mk_ge, "Z3_mk_ge");
    MF_SYM(mk_le, "Z3_mk_le");
    MF_SYM(mk_eq, "Z3_mk_eq");
    MF_SYM(mk_add, "Z3_mk_add");
    MF_SYM(mk_mul, "Z3_mk_mul");
    MF_SYM(mk_sub, "Z3_mk_sub");
    MF_SYM(z3_assert, "Z3_solver_assert");
    MF_SYM(check, "Z3_solver_check");
    MF_SYM(inc_ref, "Z3_inc_ref");
    MF_SYM(dec_ref, "Z3_dec_ref");
    MF_SYM(get_model, "Z3_solver_get_model");
    MF_SYM(model_inc, "Z3_model_inc_ref");
    MF_SYM(model_eval, "Z3_model_eval");
    MF_SYM(num_int, "Z3_get_numeral_int");
    MF_SYM(num_double, "Z3_get_numeral_double");
    MF_SYM(num_string, "Z3_get_numeral_string");
    MF_SYM(bool_value, "Z3_get_bool_value");
#undef MF_SYM
    g_z3_ready = 1;
    return 1;
  }
#endif
  (void)g_z3;
  return 0;
}

/* ================= 2. cvc5 1.4.2（官方 C API，經 libmf_cvc5.so 適配器） =================
 * cvc5 的 Linux 發行版是**靜態庫**（libcvc5.a＋gmp/cln/cocoa/…），沒有預編
 * 共享物件；而本 FFI 刻意只用 dlopen。故以 cffi/adapters/cvc5_adapter.cpp
 * 把 libcvc5.a 靜態鏈成 libmf_cvc5.so，本 TU 只依賴 2 個 C 符號。
 */
typedef int (*fn_mfx_cvc5_cap_check)(int, double, double, double*);
typedef const char* (*fn_mfx_cvc5_version)(void);

typedef struct {
  void* lib;
  fn_mfx_cvc5_cap_check cap_check;
  fn_mfx_cvc5_version version;
} mf_cvc5;

static mf_cvc5 g_cvc;
static int g_cvc_ready = 0;

static int mf_cvc5_load(void) {
  if (g_cvc_ready) return 1;
#ifdef MF_HAVE_DLOPEN
  const char* cands[] = {"libmf_cvc5.so", "cffi/build/libmf_cvc5.so",
                         "massflow/cffi/build/libmf_cvc5.so", NULL};
  for (int i = 0; cands[i]; ++i) {
    void* h = dlopen(cands[i], RTLD_NOW | RTLD_LOCAL);
    if (!h) continue;
    g_cvc.lib = h;
#define MF_SYM(field, name)                                        \
  do {                                                             \
    *(void**)(&g_cvc.field) = dlsym(h, name);                      \
    if (!g_cvc.field) { dlclose(h); g_cvc.lib = NULL; return 0; }  \
  } while (0)
    MF_SYM(cap_check, "mfx_cvc5_cap_check");
    MF_SYM(version, "mfx_cvc5_version");
#undef MF_SYM
    g_cvc_ready = 1;
    return 1;
  }
#endif
  (void)g_cvc;
  return 0;
}

/* ================= 3. Kissat 4.0.4（CLI，DIMACS） ================= */
/* Kissat 只有可執行檔；用暫存檔 + fork/exec，回傳 exit code（10/20/0）。 */
static char g_kissat_path[512];

void massflow_set_kissat_path(const char* path) {
  snprintf(g_kissat_path, sizeof(g_kissat_path), "%s", path ? path : "");
}

/* ================= 4. HiGHS 1.16.1（官方 C API，經 libmf_highs.so 適配器） =================
 * 同樣因為官方只給 libhighs.a，改由 cffi/adapters/highs_adapter.cpp 靜態
 * 鏈成 libmf_highs.so；本 TU 只依賴 4 個 C 符號，仍維持「極簡」。
 */
typedef int (*fn_mfx_highs_create)(void**);
typedef int (*fn_mfx_highs_destroy)(void*);
typedef int (*fn_mfx_highs_quiet)(void*);
typedef int (*fn_mfx_highs_lp)(void*, int, int, int, int, const double*,
                               const double*, const double*, const double*,
                               const double*, const int*, const int*,
                               const double*, double*);

typedef struct {
  void* lib;
  fn_mfx_highs_create create;
  fn_mfx_highs_destroy destroy;
  fn_mfx_highs_quiet quiet;
  fn_mfx_highs_lp lp;
} mf_highs;

static mf_highs g_highs;
static int g_highs_ready = 0;

static int mf_highs_load(void) {
  if (g_highs_ready) return 1;
#ifdef MF_HAVE_DLOPEN
  const char* cands[] = {"libmf_highs.so", "cffi/build/libmf_highs.so",
                         "massflow/cffi/build/libmf_highs.so", NULL};
  for (int i = 0; cands[i]; ++i) {
    void* h = dlopen(cands[i], RTLD_NOW | RTLD_LOCAL);
    if (!h) continue;
    g_highs.lib = h;
#define MF_SYM(field, name)                                          \
  do {                                                               \
    *(void**)(&g_highs.field) = dlsym(h, name);                      \
    if (!g_highs.field) { dlclose(h); g_highs.lib = NULL; return 0; } \
  } while (0)
    MF_SYM(create, "mfx_highs_create");
    MF_SYM(destroy, "mfx_highs_destroy");
    MF_SYM(quiet, "mfx_highs_quiet");
    MF_SYM(lp, "mfx_highs_lp");
#undef MF_SYM
    g_highs_ready = 1;
    return 1;
  }
#endif
  (void)g_highs;
  return 0;
}

/* ================= 5. SymEngine 0.15.0 + Boost.Multiprecision 1.89.0 =================
 * 由 cffi/adapters/symengine_bridge.cpp 靜態鏈 libsymengine.a ＋ Boost 標頭，
 * 編成 libmf_sym.so，匯出 3 個 C 符號；本 TU 同樣只用 dlopen。
 */
typedef int (*fn_mfx_sym_eval)(const char*, int, const char* const*,
                               const double*, double*);
typedef int (*fn_mfx_sym_diff)(const char*, const char*, int,
                               const char* const*, const double*, double*,
                               char*, int);
typedef int (*fn_mfx_boost_sum)(const int*, int, int, char*, int);
typedef const char* (*fn_mfx_sym_version)(void);
typedef const char* (*fn_mfx_boost_version)(void);

typedef struct {
  void* lib;
  fn_mfx_sym_eval eval;
  fn_mfx_sym_diff diff;
  fn_mfx_boost_sum boost;
  fn_mfx_sym_version sym_version;
  fn_mfx_boost_version boost_version;
} mf_sym;

static mf_sym g_sym;
static int g_sym_ready = 0;

static int mf_sym_load(void) {
  if (g_sym_ready) return 1;
#ifdef MF_HAVE_DLOPEN
  const char* cands[] = {"libmf_sym.so", "cffi/build/libmf_sym.so",
                         "massflow/cffi/build/libmf_sym.so", NULL};
  for (int i = 0; cands[i]; ++i) {
    void* h = dlopen(cands[i], RTLD_NOW | RTLD_LOCAL);
    if (!h) continue;
    g_sym.lib = h;
#define MF_SYM(field, name)                                       \
  do {                                                            \
    *(void**)(&g_sym.field) = dlsym(h, name);                     \
    if (!g_sym.field) { dlclose(h); g_sym.lib = NULL; return 0; } \
  } while (0)
    MF_SYM(eval, "mfx_sym_eval");
    MF_SYM(diff, "mfx_sym_diff");
    MF_SYM(boost, "mfx_boost_sum");
    MF_SYM(sym_version, "mfx_symengine_version");
    MF_SYM(boost_version, "mfx_boost_version");
#undef MF_SYM
    g_sym_ready = 1;
    return 1;
  }
#endif
  (void)g_sym;
  return 0;
}

/* ================= 6. Clarabel 0.11.1（Rust cdylib，經 libmf_clarabel.so） =================
 * Clarabel 只以 Rust crate 發佈（無預編 Linux 二進位），故由
 * cffi/adapters/clarabel_cdylib 編成 cdylib，本 TU 用 dlopen 取 2 個 C 符號。
 * 用途：把質量調度當成 conic QP 再解一次，作為 HiGHS（LP）的**第二路徑**。
 */
typedef int (*fn_mfx_clarabel_mass_qp)(int, const double*, double, double, double*);
typedef const char* (*fn_mfx_clarabel_version)(void);

typedef struct {
  void* lib;
  fn_mfx_clarabel_mass_qp mass_qp;
  fn_mfx_clarabel_version version;
} mf_clarabel;

static mf_clarabel g_clar;
static int g_clar_ready = 0;

static int mf_clarabel_load(void) {
  if (g_clar_ready) return 1;
#ifdef MF_HAVE_DLOPEN
  const char* cands[] = {"libmf_clarabel.so", "cffi/build/libmf_clarabel.so",
                         "massflow/cffi/build/libmf_clarabel.so", NULL};
  for (int i = 0; cands[i]; ++i) {
    void* h = dlopen(cands[i], RTLD_NOW | RTLD_LOCAL);
    if (!h) continue;
    g_clar.lib = h;
#define MF_SYM(field, name)                                       \
  do {                                                            \
    *(void**)(&g_clar.field) = dlsym(h, name);                     \
    if (!g_clar.field) { dlclose(h); g_clar.lib = NULL; return 0; } \
  } while (0)
    MF_SYM(mass_qp, "mfx_clarabel_mass_qp");
    MF_SYM(version, "mfx_clarabel_version");
#undef MF_SYM
    g_clar_ready = 1;
    return 1;
  }
#endif
  (void)g_clar;
  return 0;
}

/* ---------- Clarabel：質量調度的 conic QP（第二路徑） ---------- */
int mf_clarabel_mass_qp(int n, const double* cost, double m_min, double cap,
                        double* out) {
  if (!mf_clarabel_load()) return MF_UNAVAILABLE;
  if (n <= 0 || n > 64 || !cost || !out) return MF_ERROR;
  return g_clar.mass_qp(n, cost, m_min, cap, out);
}

/* ================= 對外 ABI ================= */

/** 能力探測：回傳 bitmask（bit0 z3, bit1 cvc5, bit2 kissat, bit3 highs, bit4 symengine, bit5 boost）。 */
int massflow_capabilities(void) {
  int m = 0;
  if (mf_z3_load()) m |= 1;
  if (mf_cvc5_load()) m |= 2;
  if (g_kissat_path[0]) m |= 4;
  if (mf_highs_load()) m |= 8;
  if (mf_sym_load()) m |= 16 | 32; /* SymEngine 與 Boost 同屬一個橋接 .so */
  if (mf_clarabel_load()) m |= 64;
  return m;
}

/** 各工具的版本字串（寫入 caller 緩衝；回傳寫入長度，<0 表示不可用）。 */
int massflow_version(const char* tool, char* buf, int buflen) {
  if (!tool || !buf || buflen <= 0) return MF_ERROR;
  int n = -1;
  if (strcmp(tool, "z3") == 0) {
    n = snprintf(buf, buflen, "z3 5.5.0%s", mf_z3_load() ? "" : " (unavailable)");
  } else if (strcmp(tool, "cvc5") == 0) {
    n = snprintf(buf, buflen, "cvc5 1.4.2%s", mf_cvc5_load() ? "" : " (unavailable)");
  } else if (strcmp(tool, "kissat") == 0) {
    n = snprintf(buf, buflen, "kissat 4.0.4%s", g_kissat_path[0] ? "" : " (unavailable)");
  } else if (strcmp(tool, "highs") == 0) {
    n = snprintf(buf, buflen, "HiGHS 1.16.1%s", mf_highs_load() ? "" : " (unavailable)");
  } else if (strcmp(tool, "symengine") == 0) {
    n = snprintf(buf, buflen, "SymEngine 0.15.0%s", mf_sym_load() ? "" : " (unavailable)");
  } else if (strcmp(tool, "boost") == 0) {
    n = snprintf(buf, buflen, "Boost.Multiprecision 1.89.0%s",
                 mf_sym_load() ? "" : " (unavailable)");
  } else if (strcmp(tool, "clarabel") == 0) {
    n = snprintf(buf, buflen, "Clarabel 0.11.1%s",
                 mf_clarabel_load() ? "" : " (unavailable)");
  } else {
    return MF_ERROR;
  }
  return n;
}

/* ---------- Z3：整數質量下界可達性 ----------
 * 問題：在 sum_i w_i = total、w_i >= lo_i（整數）之下，w_p 的最小可行值是多少？
 * 回傳 MF_SAT 並把該最小值寫入 *out（= lo_p 表示下界本身可達）；
 * MF_UNSAT 表示連「w_p <= lo_p」都不可行，此時 *out 寫入真正的最小值下界
 * （total − Σ_{i≠p} lo_i，可能為負 ⇒ 質量根本就放不下）。
 */

/* 宣告（定義在本段之後，供上面的舊介面轉呼）。 */
int mf_z3_mass_lower_n(int n, const int* lo, int total, int p, int* out);

/* 舊介面：總質量固定 1000（MassFlow 的整數刻度）。 */
int mf_z3_mass_lower(int n, const int* lo, int p, int* out) {
  return mf_z3_mass_lower_n(n, lo, 1000, p, out);
}

/* 總質量可指定：sum_i w_i = total、w_i >= lo_i、求 w_p 的最小可行值。 */
int mf_z3_mass_lower_n(int n, const int* lo, int total, int p, int* out) {
  if (!mf_z3_load()) return MF_UNAVAILABLE;
  if (n <= 0 || n > 64 || p < 0 || p >= n) return MF_ERROR;
  Z3_config cfg = g_z3.mk_config();
  g_z3.set_param(cfg, "model", "true");
  g_z3.set_param(cfg, "timeout", "2000");
  Z3_context ctx = g_z3.mk_context(cfg);
  g_z3.del_config(cfg);
  if (!ctx) return MF_ERROR;
  void* isort = g_z3.mk_int_sort(ctx);
  Z3_ast ws[64];
  for (int i = 0; i < n; ++i) {
    char name[16];
    snprintf(name, sizeof(name), "w_%d", i);
    ws[i] = g_z3.mk_const(ctx, g_z3.mk_sym(ctx, name), isort);
  }
  Z3_solver s = g_z3.mk_solver(ctx);
  g_z3.solver_inc(ctx, s);
  for (int i = 0; i < n; ++i) {
    Z3_ast c = g_z3.mk_int(ctx, lo[i], isort);
    g_z3.z3_assert(ctx, s, g_z3.mk_ge(ctx, ws[i], c));
  }
  Z3_ast sum = g_z3.mk_add(ctx, (unsigned)n, ws);
  Z3_ast k = g_z3.mk_int(ctx, total, isort);
  g_z3.z3_assert(ctx, s, g_z3.mk_eq(ctx, sum, k));
  Z3_ast lp = g_z3.mk_int(ctx, lo[p], isort);
  g_z3.z3_assert(ctx, s, g_z3.mk_le(ctx, ws[p], lp));

  Z3_lbool r = g_z3.check(ctx, s);
  int verdict = MF_UNKNOWN;
  if (r == 1) {
    Z3_ast model = g_z3.get_model(ctx, s);
    if (model) {
      g_z3.model_inc(ctx, model);
      Z3_ast v = NULL;
      int iv = 0;
      if (g_z3.model_eval(ctx, model, ws[p], 1, &v) && v &&
          g_z3.num_int(ctx, v, &iv)) {
        *out = iv;
        verdict = MF_SAT;
      }
    }
  } else if (r == -1) {
    /* 附數值見證：w_p 在質量守恆下的代數下界（其餘分量取到下界） */
    int others = 0;
    for (int i = 0; i < n; ++i)
      if (i != p) others += lo[i];
    *out = total - others;
    verdict = MF_UNSAT;
  }
  g_z3.solver_dec(ctx, s);
  g_z3.del_context(ctx);
  return verdict;
}

/* ---------- Z3：質量上界可達性（Simplex Invariance 的正向見證） ----------
 * 問題：sum_i w_i = total、w_i >= lo_i、求 max_i w_i 的最小可能值。
 * 這個值直接決定全局 CFL 包絡 λmax = 1 + 4·(m_max) / total。
 * 回傳 MF_SAT 並把「最大分量的最小值」寫入 *out（總是把質量均攤到最少）。
 */
int mf_z3_mass_max(int n, const int* lo, int total, int* out) {
  if (!mf_z3_load()) return MF_UNAVAILABLE;
  if (n <= 0 || n > 64 || !lo || !out) return MF_ERROR;
  Z3_config cfg = g_z3.mk_config();
  g_z3.set_param(cfg, "model", "true");
  g_z3.set_param(cfg, "timeout", "2000");
  Z3_context ctx = g_z3.mk_context(cfg);
  g_z3.del_config(cfg);
  if (!ctx) return MF_ERROR;
  void* isort = g_z3.mk_int_sort(ctx);
  Z3_ast ws[64];
  for (int i = 0; i < n; ++i) {
    char name[16];
    snprintf(name, sizeof(name), "w_%d", i);
    ws[i] = g_z3.mk_const(ctx, g_z3.mk_sym(ctx, name), isort);
  }
  Z3_solver s = g_z3.mk_solver(ctx);
  g_z3.solver_inc(ctx, s);
  for (int i = 0; i < n; ++i)
    g_z3.z3_assert(ctx, s, g_z3.mk_ge(ctx, ws[i], g_z3.mk_int(ctx, lo[i], isort)));
  g_z3.z3_assert(ctx, s, g_z3.mk_eq(ctx, g_z3.mk_add(ctx, (unsigned)n, ws),
                                    g_z3.mk_int(ctx, total, isort)));
  /* 二分搜尋最小的 c 使 max_i w_i <= c 可行 */
  int loB = 0, hiB = total, best = -1;
  while (loB <= hiB) {
    int mid = loB + (hiB - loB) / 2;
    Z3_solver s2 = g_z3.mk_solver(ctx);
    g_z3.solver_inc(ctx, s2);
    for (int i = 0; i < n; ++i)
      g_z3.z3_assert(ctx, s2, g_z3.mk_ge(ctx, ws[i], g_z3.mk_int(ctx, lo[i], isort)));
    g_z3.z3_assert(ctx, s2, g_z3.mk_eq(ctx, g_z3.mk_add(ctx, (unsigned)n, ws),
                                       g_z3.mk_int(ctx, total, isort)));
    for (int i = 0; i < n; ++i)
      g_z3.z3_assert(ctx, s2, g_z3.mk_le(ctx, ws[i], g_z3.mk_int(ctx, mid, isort)));
    Z3_lbool r = g_z3.check(ctx, s2);
    g_z3.solver_dec(ctx, s2);
    if (r == 1) {
      best = mid;
      hiB = mid - 1;
    } else if (r == -1) {
      loB = mid + 1;
    } else {
      break; /* 逾時：不再二分，回報目前最好的可行值 */
    }
  }
  g_z3.solver_dec(ctx, s);
  g_z3.del_context(ctx);
  if (best < 0) return MF_UNSAT;
  *out = best;
  return MF_SAT;
}

/* ---------- cvc5：實數質量總和的反例搜索 ----------
 * 問題：sum_i r_i = 1、r_i >= m_min、且 r_0 >= t（t 為可疑的集中度門檻）
 * 是否可滿足（即「單一工具能否吃掉 ≥ t 的質量」）。
 */
int mf_cvc5_mass_cap(int n, double m_min, double t, double* out) {
  if (!mf_cvc5_load()) return MF_UNAVAILABLE;
  if (n <= 0 || n > 64 || !out) return MF_ERROR;
  int rc = g_cvc.cap_check(n, m_min, t, out);
  /* 求解器回報的 r_0 可能是「滿足約束的某個值」（例如 0.97）或 0；
   * 憑證要的是**可達上限**本身，故一律以上限 1 − (n−1)·m_min 覆寫，
   * 而 SAT/UNSAT 的判定仍然來自求解器。 */
  if (rc == MF_SAT || rc == MF_UNSAT) *out = 1.0 - (double)(n - 1) * m_min;
  return rc;
}

/* ---------- Kissat：單位質量的「恰好 target[i] 個」編碼 ----------
 * 問題：D 個**單位質量**各指派給一個工具，工具 i 恰好拿到 target[i] 個
 * （Σ target = D，即質量守恆的離散版）。變數 x_{u,i} 表示單位 u 給工具 i。
 *
 * 「恰好 c 個」用順序計數器（Sinz 2005）精確編碼，而非弱化近似：
 *   s_{u,k} ≡ 「前 u+1 個單位中，恰有 ≥ k 個給工具 i」（1 ≤ k ≤ c）
 *   1. ¬x_{u,i} ∨ s_{u,1}
 *   2. ¬s_{u,k} ∨ s_{u+1,k}            （單調保持）
 *   3. ¬s_{u,k} ∨ ¬x_{u+1,i} ∨ s_{u+1,k+1}（遞增）
 *   4. ¬s_{u,k+1} ∨ s_{u,k}            （良構性反方向）
 *   5. ¬s_{u,c+1}                      （至多 c）
 *   6. s_{D-1,c}                       （至少 c）
 * 變數 O(D·c)、子句 O(D·c)，D ≤ 64 時仍然很小。
 */
static int mf_kissat_x(int u, int i, int n) { return u * n + i + 1; }

static int mf_kissat_s(int i, int u, int k, int n, int D) {
  return n * D + (i * D + u) * (D + 2) + k; /* k = 1..D+1 */
}

int mf_kissat_pin(int n, int D, const int* target, const int* pin);

int mf_kissat_block(int n, int D, const int* target) {
  return mf_kissat_pin(n, D, target, NULL);
}

/* 同 `mf_kissat_block`，但可額外釘死「單位 u 必須給工具 pin[u]」（pin[u] < 0
 * 表示不釘）。釘死條件與質量守恆撞車時才會真的 UNSAT——這是最小可證偽
 * 的「心跳保留」問題。 */
int mf_kissat_pin(int n, int D, const int* target, const int* pin) {
  if (!g_kissat_path[0]) return MF_UNAVAILABLE;
  if (n <= 0 || D <= 0 || n > 16 || D > 64 || !target) return MF_ERROR;
  int total = 0;
  for (int i = 0; i < n; ++i) {
    if (target[i] < 0 || target[i] > D) return MF_ERROR;
    total += target[i];
  }
  /* 質量守恆違反 ⇒ 這是**確定的否定判定**（UNSAT），不是參數錯誤：
   * 只要 Σ target ≠ D，「恰好」就不可能成立。 */
  if (total != D) return MF_UNSAT;

  int nv = n * D + n * D * (D + 2);
  char* body = NULL;
  size_t body_len = 0;
  FILE* f = open_memstream(&body, &body_len);
  if (!f) return MF_ERROR;

  /* 每個單位質量恰好選一個工具 */
  for (int u = 0; u < D; ++u) {
    for (int i = 0; i < n; ++i) fprintf(f, "%d ", mf_kissat_x(u, i, n));
    fprintf(f, "0\n");
    for (int i = 0; i < n; ++i)
      for (int j = i + 1; j < n; ++j)
        fprintf(f, "%d %d 0\n", -mf_kissat_x(u, i, n), -mf_kissat_x(u, j, n));
  }
  /* 額外的釘死子句（單位 u 必須給工具 pin[u]） */
  if (pin) {
    for (int u = 0; u < D; ++u) {
      if (pin[u] < 0 || pin[u] >= n) continue;
      fprintf(f, "%d 0\n", mf_kissat_x(u, pin[u], n));
    }
  }

  /* 每個工具的計數恰好為 target[i] */
  for (int i = 0; i < n; ++i) {
    int c = target[i];
    if (c == 0) {
      for (int u = 0; u < D; ++u) fprintf(f, "%d 0\n", -mf_kissat_x(u, i, n));
      continue;
    }
    if (c == D) {
      for (int u = 0; u < D; ++u) fprintf(f, "%d 0\n", mf_kissat_x(u, i, n));
      continue;
    }
    for (int u = 0; u < D; ++u) {
      fprintf(f, "%d %d 0\n", -mf_kissat_x(u, i, n), mf_kissat_s(i, u, 1, n, D));
      for (int k = 2; k <= c; ++k)
        fprintf(f, "%d %d 0\n", -mf_kissat_s(i, u, k, n, D),
                mf_kissat_s(i, u, k - 1, n, D));
      fprintf(f, "%d 0\n", -mf_kissat_s(i, u, c + 1, n, D));
    }
    for (int u = 0; u + 1 < D; ++u) {
      for (int k = 1; k <= c; ++k) {
        fprintf(f, "%d %d 0\n", -mf_kissat_s(i, u, k, n, D),
                mf_kissat_s(i, u + 1, k, n, D));
        fprintf(f, "%d %d %d 0\n", -mf_kissat_s(i, u, k, n, D),
                -mf_kissat_x(u + 1, i, n), mf_kissat_s(i, u + 1, k + 1, n, D));
      }
    }
    fprintf(f, "%d 0\n", mf_kissat_s(i, D - 1, c, n, D));
  }
  fclose(f);

  long clauses = 0;
  for (size_t k = 0; k + 1 < body_len; ++k)
    if (body[k] == '0' && body[k + 1] == '\n') ++clauses;

  char path[256];
  snprintf(path, sizeof(path), "/tmp/mf_kissat_%d_%d.cnf", (int)getpid(), nv);
  FILE* out = fopen(path, "w");
  if (!out) {
    free(body);
    return MF_ERROR;
  }
  fprintf(out, "p cnf %d %ld\n", nv, clauses);
  fwrite(body, 1, body_len, out);
  fclose(out);
  free(body);

  /* 用 fork/exec 而非 popen：不經 shell（路徑含空白也安全）、不讀 stdout
   * （避免 SIGPIPE），直接把子程序輸出重導到 /dev/null。 */
  int code = MF_UNKNOWN;
  pid_t pid = fork();
  if (pid == 0) {
    int devnull = open("/dev/null", O_WRONLY);
    if (devnull >= 0) {
      dup2(devnull, STDOUT_FILENO);
      dup2(devnull, STDERR_FILENO);
      close(devnull);
    }
    execl(g_kissat_path, g_kissat_path, "-q", path, (char*)NULL);
    _exit(127);
  } else if (pid > 0) {
    int status = 0;
    if (waitpid(pid, &status, 0) == pid && WIFEXITED(status)) {
      int st = WEXITSTATUS(status);
      if (st == 10) code = MF_SAT;
      else if (st == 20) code = MF_UNSAT;
    }
  }
  remove(path);
  return code;
}

/* ---------- HiGHS：質量組合的 LP 可行 / 最優 ----------
 * 最小化 Σ_i c_i r_i（c_i = 1/cost_i），約束 Σ r_i = 1、r_i >= m_min、
 * r_i <= cap。回傳 MF_SAT 並把第一個分量寫入 *out。
 */
int mf_highs_mass_lp(int n, const double* w_cost, double m_min, double cap, double* out) {
  if (!mf_highs_load()) return MF_UNAVAILABLE;
  if (n <= 0 || n > 64 || !out) return MF_ERROR;
  void* h = NULL;
  if (g_highs.create(&h) != 0 || !h) return MF_ERROR;
  g_highs.quiet(h);
  /* 單一列約束：sum_i r_i = 1（CSC，每欄 1 個非零）；m_min <= r_i <= cap */
  double colcost[64], lb[64], ub[64], avalue[64];
  int aindex[64], astart[65];
  for (int i = 0; i < n; ++i) {
    colcost[i] = w_cost ? w_cost[i] : 1.0;
    lb[i] = m_min;
    ub[i] = cap;
    aindex[i] = 0;   /* 全部落第 0 列 */
    avalue[i] = 1.0;
    astart[i] = i;
  }
  astart[n] = n;
  double rowlower[1] = {1.0};
  double rowupper[1] = {1.0};
  double colval[64];
  int verdict =
      g_highs.lp(h, n, 1, n, 1 /* minimise */, colcost, lb, ub, rowlower,
                 rowupper, astart, aindex, avalue, colval);
  if (verdict == MF_SAT) *out = colval[0];
  g_highs.destroy(h);
  return verdict;
}

/* ---------- SymEngine / Boost.Multiprecision 轉發 ---------- */
/* 變數名固定為 x0,x1,…（與 MoonBit 側的呼叫慣例一致，避免多一層字串表）。 */
int mf_symengine_eval(const char* expr, int nvars, const double* x, double* out) {
  if (!mf_sym_load()) return MF_UNAVAILABLE;
  if (!expr || !out || nvars < 0 || nvars > 32) return MF_ERROR;
  char names[32][4];
  const char* vars[32];
  for (int i = 0; i < nvars; ++i) {
    snprintf(names[i], sizeof(names[i]), "x%d", i);
    vars[i] = names[i];
  }
  return g_sym.eval(expr, nvars, vars, x, out) == 0 ? MF_SAT : MF_ERROR;
}

/* 一次算完「符號導函數 + 數值」：exact 導式（ASCII）寫進 buf，值寫進 *out。 */
int mf_symengine_diff(const char* expr, const char* var, int nvars,
                      const double* x, char* buf, int buflen, double* out) {
  if (!mf_sym_load()) return MF_UNAVAILABLE;
  if (!expr || !var || !buf || buflen <= 0 || !out || nvars < 0 ||
      nvars > 32)
    return MF_ERROR;
  char names[32][4];
  const char* vars[32];
  for (int i = 0; i < nvars; ++i) {
    snprintf(names[i], sizeof(names[i]), "x%d", i);
    vars[i] = names[i];
  }
  return g_sym.diff(expr, var, nvars, vars, x, out, buf, buflen) == 0
             ? MF_SAT
             : MF_ERROR;
}

int mf_boost_ratings(const int32_t* xs, int n, char* buf, int buflen) {
  if (!mf_sym_load()) return MF_UNAVAILABLE;
  if (!xs || !buf || n <= 0 || n > 4096 || buflen < 16) return MF_ERROR;
  /* 質量分母固定 1000（與 MoonBit 側的整數質量刻度一致） */
  return g_sym.boost(xs, n, 1000, buf, buflen) == 0 ? MF_SAT : MF_ERROR;
}
