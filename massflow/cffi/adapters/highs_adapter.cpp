/* MassFlow x HiGHS 1.16.1 adapter (C++ TU, exports plain C symbols)
 * ------------------------------------------------------------------
 * Why this layer: HiGHS ships only a C++ static library (`libhighs.a`) --
 * there is no prebuilt Linux shared object -- while the MassFlow FFI is
 * deliberately dlopen-only. So we link `libhighs.a` statically into a small
 * `libmf_highs.so` which `massflow_ffi.c` loads with dlopen("libmf_highs.so").
 * The FFI translation unit itself stays pure C, and the FFI still loads fine
 * when HiGHS is missing.
 */
#include <cstddef>

extern "C" {
/* Official C API (highs/interfaces/highs_c_api.h), signatures aligned to 1.16.1 */
void* Highs_create(void);
void Highs_destroy(void* highs);
int Highs_setBoolOptionValue(void* highs, const char* name, int value);
int Highs_setDoubleOptionValue(void* highs, const char* name, double value);
int Highs_setIntOptionValue(void* highs, const char* name, int value);
int Highs_setStringOptionValue(void* highs, const char* name, const char* value);
int Highs_passLp(void* highs, int num_col, int num_row, int num_nz, int a_format,
                 int sense, double offset, const double* col_cost,
                 const double* col_lower, const double* col_upper,
                 const double* row_lower, const double* row_upper,
                 const int* a_start, const int* a_index, const double* a_value);
int Highs_run(void* highs);
int Highs_getModelStatus(void* highs);
int Highs_getDoubleInfoValue(void* highs, const char* info, double* value);
int Highs_getSolution(void* highs, double* col_value, double* col_dual,
                      double* row_value, double* row_dual);
}

extern "C" int mfx_highs_create(void** out) {
  if (!out) return -2;
  void* h = Highs_create();
  if (!h) return -2;
  *out = h;
  return 0;
}

extern "C" int mfx_highs_destroy(void* h) {
  if (h) Highs_destroy(h);
  return 0;
}

extern "C" int mfx_highs_quiet(void* h) {
  if (!h) return -2;
  Highs_setBoolOptionValue(h, "output_flag", 0);
  Highs_setBoolOptionValue(h, "log_to_console", 0);
  Highs_setStringOptionValue(h, "presolve", "on");
  return 0;
}

/* Returns the MassFlow status code: 10 = optimal, 20 = infeasible,
 * 0 = unknown, -2 = error. col_value is filled on 10. */
extern "C" int mfx_highs_lp(void* h, int ncol, int nrow, int nnz, int sense,
                            const double* col_cost, const double* col_lower,
                            const double* col_upper, const double* row_lower,
                            const double* row_upper, const int* a_start,
                            const int* a_index, const double* a_value,
                            double* col_value) {
  if (!h || !col_cost || !col_lower || !col_upper || !row_lower ||
      !row_upper || !a_start || !a_index || !a_value || !col_value)
    return -2;
  /* a_format = 1 => kHighsMatrixFormatColwise (CSC) */
  int rc = Highs_passLp(h, ncol, nrow, nnz, 1, sense, 0.0, col_cost, col_lower,
                        col_upper, row_lower, row_upper, a_start, a_index,
                        a_value);
  if (rc != 0) return -2;
  rc = Highs_run(h);
  if (rc != 0) return -2;
  int st = Highs_getModelStatus(h);
  if (st != 7) return (st == 8) ? 20 : 0; /* 7 = Optimal, 8 = Infeasible */
  rc = Highs_getSolution(h, col_value, nullptr, nullptr, nullptr);
  if (rc != 0) return -2;
  return 10;
}
