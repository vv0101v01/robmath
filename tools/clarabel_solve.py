#!/usr/bin/env python3
"""Clarabel SDP bridge for robmath U6 (SOS search).

Reads a problem JSON file, solves the SOS Gram-matrix SDP with Clarabel
(interior-point method, Rust), and writes a solution JSON file.

Problem JSON schema:
    {
      "basis": [[i, j], ...],          # monomial exponents of z (x^i y^j)
      "p": [[i, j, num, den], ...],    # sparse coefficients of p, exact
                                       # rationals num/den (integers)
      "objective": "max_t" | "feasibility"
    }

Solution JSON schema:
    {
      "status": "Solved" | "PrimalInfeasible" | ...,
      "Q": [[float, ...], ...],        # Gram matrix (doubles)
      "t": float,                      # achieved margin (max_t mode)
      "r_prim": float, "r_dual": float,
      "iterations": int
    }

The SDP: find symmetric Q >= 0 with z^T Q z = p, i.e.
  * variables: upper-triangle entries of Q (+ margin t in max_t mode)
  * equalities: for each exponent e, sum_{a+b=e} w_ab Q_ab = p_e
    (w_ab = 1 if a == b else 2, since z^T Q z counts Q_ab + Q_ba)
  * cone: Q - t*I in the PSD cone (Clarabel PSDTriangleConeT, which uses
    sqrt(2) scaling on off-diagonal entries of the triangle vectorization)

The MoonBit side rationally reconstructs Q and verifies it *exactly*
(sos_verify12), so floating-point output here is only a search hint.
"""

import json
import math
import sys

import clarabel
import numpy as np
from scipy import sparse


def tri_index(n, i, j):
    """Column-major upper-triangle index of (i, j), i <= j."""
    # columns j = 0..n-1, within column j rows i = 0..j
    return j * (j + 1) // 2 + i


def solve_sdp(basis, p_coeffs, objective):
    n = len(basis)
    nq = n * (n + 1) // 2
    use_t = objective == "max_t"
    nvar = nq + (1 if use_t else 0)
    t_idx = nq if use_t else -1

    # --- equality constraints: coefficient matching -------------------------
    # collect all exponents appearing in z_a z_b or in p
    exps = {}
    for a in range(n):
        for b in range(n):
            e = (basis[a][0] + basis[b][0], basis[a][1] + basis[b][1])
            exps.setdefault(e, []).append((a, b))
    for entry in p_coeffs:
        exps.setdefault((entry[0], entry[1]), [])

    eq_rows = []
    eq_rhs = []
    p_map = {}
    for i, j, num, den in p_coeffs:
        p_map[(i, j)] = p_map.get((i, j), 0.0) + num / den
    for e, pairs in sorted(exps.items()):
        row = np.zeros(nvar)
        seen = set()
        for (a, b) in pairs:
            # canonicalize: (a, b) and (b, a) are the same unordered pair
            i, j = (a, b) if a <= b else (b, a)
            if (i, j) in seen:
                continue
            seen.add((i, j))
            w = 1.0 if i == j else 2.0
            row[tri_index(n, i, j)] += w
        eq_rows.append(row)
        eq_rhs.append(p_map.get(e, 0.0))
    A_eq = np.array(eq_rows) if eq_rows else np.zeros((0, nvar))
    b_eq = np.array(eq_rhs)

    # --- PSD constraint: vec(Q - t I) with sqrt(2) off-diagonal scaling -----
    psd_rows = []
    for j in range(n):
        for i in range(j + 1):
            row = np.zeros(nvar)
            scale = 1.0 if i == j else math.sqrt(2.0)
            row[tri_index(n, i, j)] = -scale
            if use_t and i == j:
                row[t_idx] = 1.0
            psd_rows.append(row)
    A_psd = np.array(psd_rows)
    b_psd = np.zeros(len(psd_rows))

    A = np.vstack([A_eq, A_psd])
    b = np.concatenate([b_eq, b_psd])
    cones = [clarabel.ZeroConeT(len(b_eq)), clarabel.PSDTriangleConeT(n)]

    P = sparse.csc_matrix((nvar, nvar))
    c = np.zeros(nvar)
    if use_t:
        c[t_idx] = -1.0  # maximize t

    settings = clarabel.DefaultSettings()
    settings.verbose = False
    settings.max_iter = 200
    solver = clarabel.DefaultSolver(
        P, c, sparse.csc_matrix(A), b, cones, settings
    )
    sol = solver.solve()

    status = str(sol.status)
    Q = [[0.0] * n for _ in range(n)]
    if sol.x is not None and len(sol.x) >= nq:
        for j in range(n):
            for i in range(j + 1):
                v = float(sol.x[tri_index(n, i, j)])
                Q[i][j] = v
                Q[j][i] = v
    t_val = float(sol.x[t_idx]) if use_t and sol.x is not None else 0.0
    return {
        "status": status,
        "Q": Q,
        "t": t_val,
        "r_prim": float(sol.r_prim) if sol.r_prim is not None else -1.0,
        "r_dual": float(sol.r_dual) if sol.r_dual is not None else -1.0,
        "iterations": int(sol.iterations) if sol.iterations is not None else -1,
    }


def main():
    if len(sys.argv) != 3:
        print("usage: clarabel_solve.py <problem.json> <solution.json>",
              file=sys.stderr)
        sys.exit(2)
    with open(sys.argv[1]) as f:
        problem = json.load(f)
    result = solve_sdp(
        problem["basis"], problem["p"], problem.get("objective", "max_t")
    )
    with open(sys.argv[2], "w") as f:
        json.dump(result, f, indent=2)
    print(f"status={result['status']} t={result['t']:.6g} "
          f"iters={result['iterations']}")


if __name__ == "__main__":
    main()
