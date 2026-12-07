#########################################################################################################################################################################
########################################################################## Display Functions ############################################################################
#########################################################################################################################################################################

# Compact representation (two-argument show)
Base.show(io :: Base.IO, :: PhantomSectionOffsets{N}) where {N} = print(io, "PhantomSectionOffsets{$N}($N partitions)")

# MIME-specific representation (three-argument show)
function Base.show(io :: Base.IO, :: MIME"text/plain", sections :: PhantomSectionOffsets)
    printstyled(io, "PhantomSectionOffsets"; bold = true, color = :cyan)
    print(io, " (byte offsets)")
    for field in (:capture_pattern, :file_identifier, :global_header)
        println(io)
        print(io, "  ", rpad(String(field), 16), ": ", getfield(sections, field))
    end
    for (p, offsets) in enumerate(sections.partitions)
        println(io)
        println(io)
        printstyled(io, "  partition $p"; bold = true, color = :cyan)
        for field in fieldnames(PhantomPartitionOffsets)
            println(io)
            print(io, "    ", rpad(String(field), 23), ": ")
            printstyled(io, getfield(offsets, field); color = :yellow)
        end
    end
    return nothing
end

#########################################################################################################################################################################
#########################################################################################################################################################################
#########################################################################################################################################################################