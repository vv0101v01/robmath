//! MassFlow x Clarabel 0.11.1 -- Rust cdylib adapter.
//!
//! Clarabel is published only as a **Rust crate** (`oxfordcontrol/Clarabel.rs`),
//! with no prebuilt Linux binary, so the MassFlow C FFI reaches it through this
//! tiny `cdylib`: `massflow_ffi.c` dlopens `libmf_clarabel.so` and calls the two
//! `extern "C"` symbols below. Everything stays in `f64` and the whole ABI is
//! four numbers in, four numbers out -- no Rust types cross the boundary.
//!
//! The problem solved is the mass-scheduling QP that HiGHS handles as an LP,
//! here in its conic form so the answer can be cross-checked against a second
//! interior-point solver:
//!
//! ```text
//!   min  (1/2) x' P x + q' x
//!   s.t. A x + s = b,  s in K
//! ```
//!
//! with `P = eps*I` (Clarabel requires a PSD `P`; using a tiny multiple of the
//! identity keeps the LP optimum while making the problem strictly convex),
//! `q_i = cost_i`, and the two equality/inequality blocks of the simplex:
//! `sum_i x_i = 1` and `m_min <= x_i <= cap`.

use clarabel::algebra::CscMatrix;
use clarabel::solver::{
    DefaultSettingsBuilder, DefaultSolver, IPSolver, NonnegativeConeT, SolverStatus, ZeroConeT,
};

/// Status codes, mirrored from `massflow/cffi/massflow_ffi.c`.
const MF_SAT: i32 = 10;
const MF_UNSAT: i32 = 20;
const MF_UNKNOWN: i32 = 0;
const MF_ERROR: i32 = -2;

/// Mass-scheduling QP: minimise `sum_i cost_i x_i` subject to `sum x = 1` and
/// `m_min <= x_i <= cap`. On success writes the first component of the optimal
/// `x` into `out_x0` (the same witness HiGHS reports) and returns `MF_SAT`.
///
/// # Safety
/// `cost` must point at `n` readable `f64`s and `out_x0` at one writable `f64`.
#[no_mangle]
pub unsafe extern "C" fn mfx_clarabel_mass_qp(
    n: i32,
    cost: *const f64,
    m_min: f64,
    cap: f64,
    out_x0: *mut f64,
) -> i32 {
    if n <= 0 || n > 64 || cost.is_null() || out_x0.is_null() {
        return MF_ERROR;
    }
    if !(m_min > 0.0) || cap < m_min || m_min * (n as f64) > 1.0 + 1e-12 {
        return MF_UNSAT;
    }
    let nn = n as usize;
    let costs = std::slice::from_raw_parts(cost, nn);

    // P = eps * I keeps the LP optimum but satisfies Clarabel's "P must be PSD"
    // contract for a strictly convex QP (eps = 1e-9).
    let eps = 1e-9;
    let mut p_rows: Vec<usize> = Vec::with_capacity(nn);
    let mut p_cols: Vec<usize> = Vec::with_capacity(nn);
    let mut p_vals: Vec<f64> = Vec::with_capacity(nn);
    for i in 0..nn {
        p_rows.push(i);
        p_cols.push(i);
        p_vals.push(eps);
    }
    let p = CscMatrix::new_from_triplets(nn, nn, p_rows.clone(), p_cols.clone(), p_vals.clone());

    /* b must follow ROW order: first the n lower-bound rows (-m_min),
     * then the n upper-bound rows (cap). */
    let mut b_in: Vec<f64> = Vec::with_capacity(2 * nn);
    for _ in 0..nn {
        b_in.push(-m_min);
    }
    for _ in 0..nn {
        b_in.push(cap);
    }

    let settings = DefaultSettingsBuilder::default()
        .verbose(false)
        .max_iter(200u32)
        .build();
    let settings = match settings {
        Ok(s) => s,
        Err(_) => return MF_ERROR,
    };

    let q: Vec<f64> = costs.to_vec();
    let cones = [ZeroConeT(1), NonnegativeConeT(2 * nn)];

    // Clarabel wants ONE stacked A (size 1 + 2n) and a flat b.
    let a_rows = 2 * nn + 1;
    let a_cols = nn;
    let mut a_sr: Vec<usize> = Vec::with_capacity(3 * nn);
    let mut a_sc: Vec<usize> = Vec::with_capacity(3 * nn);
    let mut a_sv: Vec<f64> = Vec::with_capacity(3 * nn);
    // equality row 0: 1s
    for i in 0..nn {
        a_sr.push(0);
        a_sc.push(i);
        a_sv.push(1.0);
    }
    // inequality rows 1..=nn: -x_i <= -m_min ; rows 1+nn..=2n: x_i <= cap
    for i in 0..nn {
        a_sr.push(1 + i);
        a_sc.push(i);
        a_sv.push(-1.0);
        a_sr.push(1 + nn + i);
        a_sc.push(i);
        a_sv.push(1.0);
    }
    let a = CscMatrix::new_from_triplets(a_rows, a_cols, a_sr, a_sc, a_sv);
    let mut b: Vec<f64> = Vec::with_capacity(1 + 2 * nn);
    b.push(1.0);
    b.extend_from_slice(&b_in);

    let mut solver = match DefaultSolver::new(&p, &q, &a, &b, &cones, settings) {
        Ok(s) => s,
        Err(_) => return MF_ERROR,
    };
    solver.solve();
    let solution = solver.solution;

    match solution.status {
        SolverStatus::Solved
        | SolverStatus::AlmostSolved => {
            *out_x0 = solution.x[0];
            MF_SAT
        }
        SolverStatus::PrimalInfeasible
        | SolverStatus::AlmostPrimalInfeasible => MF_UNSAT,
        _ => MF_UNKNOWN,
    }
}

/// Version string so the FFI can report what it actually linked.
#[no_mangle]
pub extern "C" fn mfx_clarabel_version() -> *const u8 {
    concat!("Clarabel 0.11.1\0").as_ptr()
}
