#########################################################################################################################################################################
########################################################################## Display Functions ############################################################################
#########################################################################################################################################################################

# Compact representation (two-argument show)
Base.show(io :: Base.IO, :: PhantomBlockData{S, R}) where {S, R} = print(io, "PhantomBlockData{$S, $R}($S singles, $R groups)")
Base.show(io :: Base.IO, :: PhantomBlockInfo{S, R}) where {S, R} = print(io, "PhantomBlockInfo{$S, $R}($S singles, $R groups)")

# MIME-specific representation (three-argument show)
function Base.show(io :: Base.IO, :: MIME"text/plain", data :: PhantomBlockData{S, R}) where {S, R}
    printstyled(io, "PhantomBlockData{$S, $R}"; bold = true, color = :cyan)
    _show_block_columns(io, data.metadata; indent = "  ")
    return nothing
end

function Base.show(io :: Base.IO, :: MIME"text/plain", block :: PhantomBlockInfo{S, R}) where {S, R}
    printstyled(io, "PhantomBlockInfo{$S, $R}"; bold = true, color = :cyan)
    _show_block_columns(io, block; indent = "  ")
    return nothing
end

# Core function of MIME-specific `show`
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