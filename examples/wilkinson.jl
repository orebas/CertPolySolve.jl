# Run "julia examples/wilkinson.jl --preview" from the checkout for a temporary project.
# Omit --preview if these packages are already in your Julia environment.
if "--preview" in ARGS
    include("../packaging/try.jl")
    Pkg.add(["Polynomials", "PolynomialRoots", "AMRVW", "MPSolve", "Nemo", "Roots"])
end

using Printf, Statistics
import CertPolySolve as CPS, Polynomials as P, PolynomialRoots, AMRVW, MPSolve, Nemo, Roots

function wilkinson(n)
    x = P.Polynomial(BigInt[0, 1])
    P.coeffs(prod(x - k for k in 1:n))  # exact, constant coefficient first
end

# For these degrees even the rounded polynomial has one root near each integer.
# Only the reference calculation gets the brackets.
function reference(a)
    setprecision(BigFloat, 512) do
        c = BigFloat.(a)
        h = BigFloat(0.25)
        [Roots.find_zero(x -> evalpoly(x, c), (k - h, k + h), Roots.Bisection())
         for k in 1:(length(c) - 1)]
    end
end

function report(name, solve, ref)
    z = sort(solve(); by=real)  # warm up, then match roots from left to right
    @assert length(z) == length(ref) && all(isfinite, z)
    μs = 1e6 * median([@elapsed solve() for _ in 1:11])
    @printf("%-27s %10.1f %14.3e %14.3e\n", name, μs,
            maximum(abs, z - ref), maximum(abs, z - (1:length(z))))
end

function compare(n)
    c = wilkinson(n)
    a = Float64.(c)  # round once, then give every numerical solver the same input
    ref = reference(a)
    R, _ = Nemo.polynomial_ring(Nemo.AcbField(128), "x")
    @printf("\nW%d   %d coefficients rounded   max root shift %.3e\n",
            n, count(c .!= a), maximum(abs, ref - (1:n)))
    println("Solver                       median μs    max |z-ref|      max |z-k|")
    report("Polynomials",              () -> P.roots(P.Polynomial(a)), ref)
    report("AMRVW",                    () -> AMRVW.roots(a), ref)
    report("PolynomialRoots",          () -> PolynomialRoots.roots(a), ref)
    report("MPSolve",                  () -> first(MPSolve.mps_roots(a)), ref)
    report("Nemo/Arb",                 () -> ComplexF64.(Nemo.roots(R(a); target=53)), ref)
    report("CertPolySolve",            () -> CPS.roots(a), ref)
    report("PolynomialRoots BigFloat", () -> PolynomialRoots.roots(BigFloat.(a)), ref)
    report("CertPolySolve BigFloat",   () -> CPS.roots(BigFloat, a), ref)

    # Control: solve the original integer polynomial, whose roots are exactly 1:n.
    report("CertPolySolve exact input", () -> CPS.roots(c), 1:n)
end

println("Julia $VERSION    BigFloat precision $(precision(BigFloat)) bits")
foreach(compare, (10, 15, 20))
