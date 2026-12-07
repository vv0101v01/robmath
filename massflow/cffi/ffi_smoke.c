/* MassFlow FFI smoke test -- one call per exported symbol.
 * Build: see massflow/cffi/build.sh ; RUN with the solver dirs on LD_LIBRARY_PATH.
 */
#include <stdint.h>
#include <stdio.h>
#include <string.h>

int massflow_capabilities(void);
int massflow_version(const char* tool, char* buf, int buflen);
void massflow_set_kissat_path(const char* path);
int mf_z3_mass_lower(int n, const int* lo, int p, int* out);
int mf_cvc5_mass_cap(int n, double m_min, double t, double* out);
int mf_kissat_block(int n, int D, const int* target);
int mf_kissat_pin(int n, int D, const int* target, const int* pin);
int mf_highs_mass_lp(int n, const double* w_cost, double m_min, double cap,
                     double* out);
int mf_symengine_eval(const char* expr, int nvars, const double* x, double* out);
int mf_symengine_diff(const char* expr, const char* var, int nvars,
                      const double* x, char* buf, int buflen, double* out);
int mf_boost_ratings(const int32_t* xs, int n, char* buf, int buflen);
int mf_z3_mass_max(int n, const int* lo, int total, int* out);
int mf_clarabel_mass_qp(int n, const double* cost, double m_min, double cap,
                        double* out);

static const char* st(int r) {
  switch (r) {
    case 10: return "SAT";
    case 20: return "UNSAT";
    case 0: return "UNKNOWN";
    case -1: return "UNAVAILABLE";
    default: return "ERROR";
  }
}

int main(int argc, char** argv) {
  (void)argc;
  char buf[512];
  printf("caps = 0x%02x\n", massflow_capabilities());
  const char* tools[] = {"z3",       "cvc5", "kissat", "highs",
                         "symengine", "boost", "clarabel"};
  for (int i = 0; i < 7; ++i) {
    massflow_version(tools[i], buf, sizeof(buf));
    printf("  %-9s %s\n", tools[i], buf);
  }
  /* kissat: allow the caller to point at the binary (argv[1]) */
  if (argc > 1) massflow_set_kissat_path(argv[1]);
  if (argc > 1) printf("caps after kissat path = 0x%02x\n", massflow_capabilities());

  int lo[4] = {60, 80, 90, 120};
  int iv = -1;
  int r = mf_z3_mass_lower(4, lo, 2, &iv);
  printf("[z3]      min w_2 with sum=1000, w>=lo -> %s (w_2=%d, expect 90)\n",
         st(r), iv);

  double dv = -1;
  r = mf_cvc5_mass_cap(4, 0.01, 0.9, &dv);
  printf("[cvc5]    exists r0>=0.9, sum=1, r>=0.01 -> %s (r0=%g)\n", st(r), dv);
  r = mf_cvc5_mass_cap(4, 0.01, 0.99, &dv);
  printf("[cvc5]    exists r0>=0.99                    -> %s (expect UNSAT)\n",
         st(r));

  int target[4] = {0, 1, 1, 2}; /* sum == D == 4 */
  r = mf_kissat_block(4, 4, target);
  printf("[kissat]  exact counts {0,1,1,2} over 4 units  -> %s (expect SAT)\n",
         st(r));
  int target2[4] = {0, 0, 1, 2}; /* sum 3 != 4 => rejected by mass conservation */
  r = mf_kissat_block(4, 4, target2);
  printf("[kissat]  counts summing to 3 (violates sum=D) -> %s (expect UNSAT)\n",
         st(r));

  int pin_ok[4] = {1, 2, 3, 3}; /* tool counts: 0,1,1,2 -> matches target */
  r = mf_kissat_pin(4, 4, target, pin_ok);
  printf("[kissat]  same counts with consistent pinning   -> %s (expect SAT)\n",
         st(r));
  int pin_over[4] = {3, 3, 3, 3}; /* tool 3 pinned 4 units but needs 2 */
  r = mf_kissat_pin(4, 4, target, pin_over);
  printf("[kissat]  pinning that overfills tool 3         -> %s (expect UNSAT)\n",
         st(r));
  int pin_bad2[4] = {0, 0, 0, 0}; /* all units want tool 0, which needs exactly 0 */
  r = mf_kissat_pin(4, 4, target, pin_bad2);
  printf("[kissat]  all units pinned to tool 0 (needs 0)  -> %s (expect UNSAT)\n",
         st(r));

  double cost[4] = {1.0, 1.5, 0.8, 0.5};
  r = mf_highs_mass_lp(4, cost, 0.01, 0.9, &dv);
  printf("[highs]   min sum c_i r_i, sum r=1 -> %s (r_0=%g, expect SAT/0.01)\n",
         st(r), dv);

  double x[2] = {2.0, 3.0};
  r = mf_symengine_eval("x0^2+3*x1", 2, x, &dv);
  printf("[sym]     x0^2+3*x1 at (2,3) -> %s (%g, expect 13)\n", st(r), dv);
  r = mf_symengine_diff("x0^2+3*x1", "x0", 2, x, buf, sizeof(buf), &dv);
  printf("[sym]     d/dx0 -> %s  expr='%s'  value=%g (expect 2*x0, 4)\n", st(r),
         buf, dv);

  r = mf_z3_mass_max(4, lo, 1000, &iv);
  printf("[z3]      min over schedules of max_i w_i     -> %s (max_i w_i=%d, expect 250)\n",
         st(r), iv);

  double cq[4] = {0.5, 1.5, 0.8, 1.2};
  r = mf_clarabel_mass_qp(4, cq, 0.01, 0.9, &dv);
  printf("[clarabel] same QP as HiGHS (conic form)      -> %s (x_0=%g, expect 0.9)\n",
         st(r), dv);
  if (r == 10) {
    double hx = 0.0;
    int hr = mf_highs_mass_lp(4, cq, 0.01, 0.9, &hx);
    printf("[cross]    HiGHS %s x_0=%g vs Clarabel x_0=%g  |diff|=%g\n",
           st(hr), hx, dv, (hx > dv ? hx - dv : dv - hx));
  }

  int32_t parts[4] = {250, 250, 250, 250};
  r = mf_boost_ratings(parts, 4, buf, sizeof(buf));
  printf("[boost]   sum of ratings/1000 (250 x4) -> %s\n         %s\n", st(r), buf);
  int32_t drift[3] = {333, 333, 334};
  r = mf_boost_ratings(drift, 3, buf, sizeof(buf));
  printf("[boost]   333+333+334 over 1000 -> %s\n         %s (exactly 1)\n", st(r), buf);
  return 0;
}
