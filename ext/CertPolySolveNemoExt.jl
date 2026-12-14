module CertPolySolveNemoExt
import CertPolySolve as CPS
import Nemo

function CPS.coefficients(p::Union{Nemo.ZZPolyRingElem,Nemo.QQPolyRingElem})
    [Rational{BigInt}(Nemo.coeff(p, i)) for i in 0:max(0, Nemo.degree(p))]
end

function (R::Nemo.ArbField)(i::CPS.DyadicInterval)
    Nemo.setunion(R(Rational{BigInt}(i.lo)), R(Rational{BigInt}(i.hi)))
end
function (C::Nemo.AcbField)(b::CPS.Box)
    R = Nemo.ArbField(precision(C))
    C(R(real(b)), R(imag(b)))
end

end
