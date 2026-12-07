/* MassFlow x SymEngine 0.15.0 + Boost.Multiprecision 1.89.0 adapter
 * ------------------------------------------------------------------
 * SymEngine has no C API and no prebuilt Linux shared object, so this C++ TU
 * wraps the pieces MassFlow actually needs:
 *
 *   mfx_sym_eval   -- evaluate a symbolic expression at x[0..n-1]
 *   mfx_sym_diff   -- partial derivative w.r.t. variable `var`, evaluated
 *   mfx_boost_sum  -- exact rational accumulation of a rating vector with
 *                     Boost.Multiprecision `cpp_dec_float_100`
 *
 * Everything crosses the boundary as plain C: `const char*` in, `double` or
 * a NUL-terminated ASCII buffer out.
 */
#include <symengine/basic.h>
#include <symengine/eval_double.h>
#include <symengine/real_double.h>
#include <symengine/parser.h>
#include <symengine/symbol.h>
#include <symengine/symengine_rcp.h>

#include <boost/multiprecision/cpp_dec_float.hpp>

#include <cstdio>
#include <cstring>
#include <string>
#include <vector>

extern "C" {

#define MFX_OK 0
#define MFX_ERROR (-2)

/* Evaluate `expr` with x[i] bound to vars[i]; vars are the symbols that may
 * appear in the expression, in the same order as x. */
int mfx_sym_eval(const char* expr, int nvars, const char* const* vars,
                 const double* x, double* out) {
  if (!expr || !out || nvars < 0 || (nvars > 0 && (!vars || !x))) return MFX_ERROR;
  try {
    SymEngine::RCP<const SymEngine::Basic> e = SymEngine::parse(expr);
    SymEngine::map_basic_basic subs;
    for (int i = 0; i < nvars; ++i) {
      subs[SymEngine::symbol(vars[i])] = SymEngine::real_double(x[i]);
    }
    *out = SymEngine::eval_double(*e->subs(subs));
    return MFX_OK;
  } catch (...) {
    return MFX_ERROR;
  }
}

/* d/dvar of `expr`: the exact derivative goes into buf (ASCII, may be NULL)
 * and its value at (vars, x) into *out (may be NULL). */
int mfx_sym_diff(const char* expr, const char* var, int nvars,
                 const char* const* vars, const double* x, double* out,
                 char* buf, int buflen) {
  if (!expr || !var || nvars < 0 || (nvars > 0 && (!vars || !x)))
    return MFX_ERROR;
  try {
    SymEngine::RCP<const SymEngine::Basic> e = SymEngine::parse(expr);
    SymEngine::RCP<const SymEngine::Basic> d = e->diff(SymEngine::symbol(var));
    if (buf && buflen > 0) {
      std::string text = d->__str__();
      std::strncpy(buf, text.c_str(), (size_t)buflen - 1);
      buf[buflen - 1] = 0;
    }
    if (out) {
      SymEngine::map_basic_basic subs;
      for (int i = 0; i < nvars; ++i) {
        subs[SymEngine::symbol(vars[i])] = SymEngine::real_double(x[i]);
      }
      *out = SymEngine::eval_double(*d->subs(subs));
    }
    return MFX_OK;
  } catch (...) {
    return MFX_ERROR;
  }
}

/* Exact-ish rating vector: sum(num[i] / common_denom) accumulated at 100
 * decimal digits, so the mass-conservation identity is checked far beyond
 * double precision. */
int mfx_boost_sum(const int* numer, int n, int common_denom, char* buf,
                  int buflen) {
  if (!numer || !buf || n <= 0 || n > 4096 || buflen < 16)
    return MFX_ERROR;
  if (common_denom == 0) return MFX_ERROR;
  using boost::multiprecision::cpp_dec_float_100;
  cpp_dec_float_100 acc = 0;
  for (int i = 0; i < n; ++i) {
    acc += cpp_dec_float_100(numer[i]) / cpp_dec_float_100(common_denom);
  }
  std::string s = acc.str(60, std::ios_base::fixed);
  std::strncpy(buf, s.c_str(), (size_t)buflen - 1);
  buf[buflen - 1] = 0;
  return MFX_OK;
}

const char* mfx_symengine_version(void) { return "SymEngine 0.15.0"; }

const char* mfx_boost_version(void) {
  return "Boost.Multiprecision 1.89.0 (cpp_dec_float_100)";
}

} /* extern "C" */
