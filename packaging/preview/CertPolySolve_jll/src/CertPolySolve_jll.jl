# Use baremodule to shave off a few KB from the serialized `.ji` file
baremodule CertPolySolve_jll
using Base
using Base: UUID
import JLLWrappers

JLLWrappers.@generate_main_file_header("CertPolySolve")
JLLWrappers.@generate_main_file("CertPolySolve", Base.UUID("6781fd2b-27d5-500f-bcf4-880213520e17"))
end  # module CertPolySolve_jll
