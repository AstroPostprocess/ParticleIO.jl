#########################################################################################################################################################################
######################################################################## Definition of Structure ########################################################################
#########################################################################################################################################################################

"""
    PhantomPartitionInfo{B}

Metadata describing a partition in a Phantom binary dump file. One MPI partition's fixed-size tuple of array blocks. Offsets are in `file.sections.partitions`.

# Type Parameters
- `B`: Number of blocks in the partition.

# Fields
- `block :: NTuple{B, PhantomBlockInfo}`: Metadata for the individual blocks in the partitions.
"""
struct PhantomPartitionInfo{B}
    blocks :: NTuple{B, PhantomBlockInfo}
end

#########################################################################################################################################################################
########################################################################## Display Functions ############################################################################
#########################################################################################################################################################################



Base.show(io :: Base.IO, data :: PhantomBlockData{S, R}) where {S, R} = print(io, "PhantomBlockData{$S, $R}($S singles, $R groups)")

function Base.show(io :: Base.IO, :: MIME"text/plain", data :: PhantomBlockData{S, R}) where {S, R}
    printstyled(io, "PhantomBlockData{$S, $R}"; bold = true, color = :cyan)
    _show_block_columns(io, data.metadata; indent = "  ")
    return nothing
end

function _show_block_columns(io :: Base.IO, block :: PhantomBlockInfo, dtypes = nothing; indent :: String = "      ")
    println(io)
    printstyled(io, indent, "columns"; bold = true, color = :blue)
    isempty(block.columns) && print(io, " (empty)")
    for (c, column) in enumerate(block.columns)
        println(io)
        print(io, indent, "  ", rpad(string(c), 6))
        printstyled(io, rpad(strip(column.name), 16); color = :green)
        isnothing(dtypes) || print(io, "  ", dtypes[Int(column.dtype_index)])
    end
    println(io)
    printstyled(io, indent, "column_groups"; bold = true, color = :magenta)
    isempty(block.column_groups) && print(io, " (empty)")
    for (g, group) in enumerate(block.column_groups)
        println(io)
        print(io, indent, "  ", rpad(string(g), 6))
        printstyled(io, rpad(strip(group.name), 16); color = :green)
        print(io, "  ", length(group.dtype_indices), " columns")
        if !isnothing(dtypes)
            for (i, index) in enumerate(group.dtype_indices)
                println(io)
                print(io, indent, "    ", i, " ", dtypes[Int(index)])
            end
        end
    end
    return nothing
end


#########################################################################################################################################################################
#########################################################################################################################################################################
#########################################################################################################################################################################