/* MassFlow x cvc5 1.4.2 adapter (C++ TU, exports plain C symbols)
 * ------------------------------------------------------------------
 * cvc5's Linux release is static-only (`libcvc5.a` + bundled gmp/cln/cocoa/...),
 * so the same pattern as HiGHS applies: link statically into `libmf_cvc5.so`
 * and let the dlopen-only FFI reach it. The official C API header is used
 * verbatim, which keeps the ABI exactly as upstream ships it.
 */
#include <cvc5/c/cvc5.h>

#include <cstdio>
#include <cstdlib>

/* Parse cvc5's rational literal ("97/100", "-3/4", "0.5") into a double. */
static double mfx_parse_real(const char* txt) {
  if (!txt) return 0.0;
  const char* slash = 0;
  for (const char* p = txt; *p; ++p)
    if (*p == '/') { slash = p; break; }
  if (!slash) return std::atof(txt);
  return std::atof(txt) / std::atof(slash + 1);
}

extern "C" {

/* MassFlow status codes, mirrored from massflow_ffi.c */
#define MFX_SAT 10
#define MFX_UNSAT 20
#define MFX_UNKNOWN 0
#define MFX_ERROR (-2)

/* Build a real constant without going through a locale-dependent printf:
 * cvc5_mk_real takes a decimal string, and "%.17g" is exact round-trip. */
static Cvc5Term mfx_real(Cvc5TermManager* tm, double v) {
  char buf[64];
  std::snprintf(buf, sizeof(buf), "%.17g", v);
  return cvc5_mk_real(tm, buf);
}

static Cvc5Term mfx_leq(Cvc5TermManager* tm, Cvc5Term a, Cvc5Term b) {
  Cvc5Term kids[2] = {a, b};
  return cvc5_mk_term(tm, CVC5_KIND_LEQ, 2, kids);
}

static Cvc5Term mfx_geq(Cvc5TermManager* tm, Cvc5Term a, Cvc5Term b) {
  Cvc5Term kids[2] = {a, b};
  return cvc5_mk_term(tm, CVC5_KIND_GEQ, 2, kids);
}

/* Feasibility of "one tool may hold mass >= t":
 *     sum_i r_i = 1,  m_min <= r_i,  r_0 >= t
 * Returns MFX_SAT and writes r_0's model value into *out_r0 when satisfiable. */
int mfx_cvc5_cap_check(int n, double m_min, double t, double* out_r0) {
  if (n <= 0 || n > 64 || !out_r0) return MFX_ERROR;
  Cvc5TermManager* tm = cvc5_term_manager_new();
  if (!tm) return MFX_ERROR;
  Cvc5* slv = cvc5_new(tm);
  if (!slv) {
    cvc5_term_manager_delete(tm);
    return MFX_ERROR;
  }
  cvc5_set_option(slv, "produce-models", "true");
  cvc5_set_option(slv, "quiet", "true");

  Cvc5Sort rs = cvc5_get_real_sort(tm);
  Cvc5Term r[64];
  for (int i = 0; i < n; ++i) {
    char nm[16];
    std::snprintf(nm, sizeof(nm), "r_%d", i);
    r[i] = cvc5_mk_const(tm, rs, nm);
  }
  Cvc5Term lo = mfx_real(tm, m_min);
  Cvc5Term one = mfx_real(tm, 1.0);
  Cvc5Term cap = mfx_real(tm, t);
  for (int i = 0; i < n; ++i) cvc5_assert_formula(slv, mfx_geq(tm, r[i], lo));

  /* sum = r_0 + r_1 + ... (n-ary ADD) */
  Cvc5Term sum = cvc5_mk_term(tm, CVC5_KIND_ADD, (size_t)n, r);
  Cvc5Term kids[2] = {sum, one};
  cvc5_assert_formula(slv, cvc5_mk_term(tm, CVC5_KIND_EQUAL, 2, kids));
  cvc5_assert_formula(slv, mfx_geq(tm, r[0], cap));

  Cvc5Result res = cvc5_check_sat(slv);
  int verdict = MFX_UNKNOWN;
  if (cvc5_result_is_sat(res)) {
    Cvc5Term v = cvc5_get_value(slv, r[0]);
    const char* txt = cvc5_term_get_real_value(v);
    if (txt) {
      *out_r0 = mfx_parse_real(txt);
      verdict = MFX_SAT;
    }
  } else if (cvc5_result_is_unsat(res)) {
    /* UNSAT 也附數值見證：解析上限 1 − (n−1)·m_min（有質量守恆時的最大 r_0） */
    *out_r0 = 1.0 - (double)(n - 1) * m_min;
    verdict = MFX_UNSAT;
  }
  cvc5_delete(slv);
  cvc5_term_manager_delete(tm);
  return verdict;
}

const char* mfx_cvc5_version(void) { return "cvc5 1.4.2 (static libcvc5.a)"; }

} /* extern "C" */
