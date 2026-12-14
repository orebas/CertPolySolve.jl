module CertPolySolveIntervalArithmeticExt
import CertPolySolve as CPS
import IntervalArithmetic as IA

IA.interval(::Type{T}, i::CPS.DyadicInterval) where {T<:Real} =
    IA.interval(T, Rational{BigInt}(i.lo), Rational{BigInt}(i.hi))
IA.interval(::Type{T}, b::CPS.Box) where {T<:Real} =
    complex(IA.interval(T, real(b)), IA.interval(T, imag(b)))
IA.interval(b::Union{CPS.Box,CPS.DyadicInterval}) = IA.interval(Float64, b)

end
