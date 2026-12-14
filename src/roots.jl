# Extensions supply the coefficients of univariate monomial-basis polynomials.
coefficients(a::AbstractVector) = a
stored_bits(x) = 0
stored_bits(x::BigFloat) = precision(x)
stored_bits(x::Complex{BigFloat}) = max(precision(real(x)), precision(imag(x)))
default_bits(a) = max(53, maximum(stored_bits, a; init=0))

"""
    solve(a; bits, goal=:accuracy, real_only=false, method=:auto, kwargs...)

Solve a univariate polynomial with the constant coefficient first. Return a
`Solution` even if a limit was reached. Inspect `goal_met` before using the answer.
Supported goals are `:accuracy`, `:approximation`, `:isolation` and `:clusters`
(with a positive `radius`). Isolation has no width target. Work limits include
`max_work_bits`, `workers` and `time_limit` (seconds). Floats denote exact stored values.
"""
function solve(p; bits=nothing, goal::Symbol=:accuracy, real_only::Bool=false,
               method::Symbol=:auto, radius=nothing, max_work_bits::Integer=65536,
               workers::Integer=1, time_limit::Real=0)
    a = coefficients(p)
    isempty(a) && throw(ArgumentError("supply at least the constant coefficient"))
    b = isnothing(bits) ? default_bits(a) : Int(bits)
    native_solve(a, b, goal, real_only, method, radius, max_work_bits, workers, time_limit)
end

# Parse an exact hexadecimal significand with a binary exponent. This avoids
# changing Julia's global BigFloat precision, or passing through Float64.
function bigmidpoint(i::DyadicInterval, bits)
    a, b = i.lo, i.hi
    if iszero(a.mantissa) || iszero(b.mantissa)
        d = iszero(a.mantissa) ? b : a
        m, e = d.mantissa, d.exponent-1
    else
        e = min(a.exponent, b.exponent)
        shift = abs(a.exponent - b.exponent)
        shift <= 8 * 1024^2 || throw(OverflowError("midpoint too large to expand"))
        m = (a.mantissa << Int(a.exponent-e)) + (b.mantissa << Int(b.exponent-e))
        e -= 1
    end
    iszero(m) && return BigFloat(0; precision=bits)
    text = string(m < 0 ? "-0x" : "0x", string(abs(m); base=16), "p", e)
    x = BigFloat(text, RoundNearest; precision=bits)
    isfinite(x) && !iszero(x) || throw(OverflowError("midpoint outside the BigFloat range"))
    x
end

function numeric(::Type{Float64}, r, bits)
    isnothing(r.value) && throw(OverflowError("no Float64 approximation available"))
    r.value
end
numeric(::Type{BigFloat}, r, bits) =
    complex(bigmidpoint(real(r.enclosure), bits), bigmidpoint(imag(r.enclosure), bits))

const OutputFloat = Union{Float64,BigFloat}
output_type(s) = s.bits > 53 ? BigFloat : Float64

function require_values(s)
    s.goal_met || throw(SolveError(s))
    s.goal === :isolation && throw(ArgumentError("isolation has no accuracy target"))
    any(r -> isnothing(r.multiplicity), s.regions) &&
        throw(ArgumentError("unresolved cluster: inspect the certified regions"))
end

"""
    roots_with_multiplicities([T,] p; kwargs...)

Return one `(complex approximation, proven multiplicity)` pair per distinct
root. A counted cluster with unknown multiplicity cannot be expanded.
"""
function roots_with_multiplicities(::Type{T}, s::Solution) where {T<:OutputFloat}
    require_values(s)
    return Tuple{Complex{T},Int}[(numeric(T, r, s.bits), r.multiplicity) for r in s.regions]
end

"""
    roots([T,] p; kwargs...)
    roots([T,] solution)

Return complex approximations repeated by proven multiplicity. Select
`T = Float64` or `BigFloat` to fix the component type. Without a type, requests
above 53 bits use BigFloat. An existing solution is never solved again.
"""
function roots(::Type{T}, s::Solution) where {T<:OutputFloat}
    pairs = roots_with_multiplicities(T, s)
    return Complex{T}[z for (z, n) in pairs for _ in 1:n]
end

"""Return only proven real roots, with multiplicities, using a real-only solve."""
function realroots(::Type{T}, s::Solution) where {T<:OutputFloat}
    s.real_only || throw(ArgumentError("expected solve(p; real_only=true)"))
    return real.(roots(T, s))
end

for f in (:roots, :roots_with_multiplicities, :realroots)
    real_only = f === :realroots
    @eval begin
        $f(s::Solution) = $f(output_type(s), s)
        $f(p; kwargs...) = $f(solve(p; real_only=$real_only, kwargs...))
        function $f(::Type{T}, p; bits=precision(T), kwargs...) where {T<:OutputFloat}
            $f(T, solve(p; bits, real_only=$real_only, kwargs...))
        end
    end
end
