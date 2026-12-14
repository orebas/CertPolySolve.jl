module CertPolySolvePolynomialsExt
import CertPolySolve as CPS
import Polynomials

function CPS.coefficients(p::Polynomials.Polynomial)
    a = Polynomials.coeffs(p)
    # Polynomials.jl drops every trailing zero, even the constant coefficient.
    isempty(a) ? [zero(eltype(a))] : a
end

end
