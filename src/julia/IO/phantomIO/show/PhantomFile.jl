#########################################################################################################################################################################
########################################################################## Display Functions ############################################################################
#########################################################################################################################################################################

# Compact representation (two-argument show)
function Base.show(io :: Base.IO, file :: PhantomFile{P, B, S, R, TI, TF}) where {P, B, S, R, TI, TF}
    print(io, "PhantomFile{$P, $B, $S, $R, $TI, $TF}(")
    show(io, file.filename)
    print(io, ")")
    return nothing
end

# MIME-specific representation (three-argument show)
function Base.show(io :: Base.IO, :: MIME"text/plain", file :: PhantomFile{P, B, S, R, TI, TF}) where {P, B, S, R, TI, TF}
    printstyled(io, "PhantomFile{$P, $B, $S, $R, $TI, $TF}"; bold = true, color = :cyan)
    println(io)
    print(io, "  file: ", file.filename)
    _show_structure_parameters(io, P, B, S, R)
    for (label, value) in (("TI (default integer)", TI), ("TF (default real)", TF))
        println(io)
        print(io, "  ", rpad(label, 24), ": ", value)
    end
    for (p, partition) in enumerate(file.partitions)
        println(io)
        println(io)
        printstyled(io, "  Partition $p"; bold = true, color = :cyan)
        _show_partition_blocks(io, partition, phantom_dtypes(file); indent = "    ")
    end
    return nothing
end

# Core function of MIME-specific `show`
function _show_structure_parameters(io :: Base.IO, P, B, S, R)
    for (label, value) in (("P (partitions)", P), ("B (blocks per partition)", B),
                           ("S (single columns)", S), ("R (column groups)", R))
        println(io)
        print(io, "  ", rpad(label, 24), ": ", value)
    end
    return nothing
end

#########################################################################################################################################################################
#########################################################################################################################################################################
#########################################################################################################################################################################