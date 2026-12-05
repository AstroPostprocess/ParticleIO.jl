abstract type AbstractPartType{I} end

struct PhantomPartType{I} <: AbstractPartType{I} end
struct GadgetPartType{I} <: AbstractPartType{I} end