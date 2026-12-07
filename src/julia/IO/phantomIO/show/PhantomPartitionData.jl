#########################################################################################################################################################################
########################################################################## Display Functions ############################################################################
#########################################################################################################################################################################

# Compact representation (two-argument show)
Base.show(io :: Base.IO, :: PhantomPartitionData{B}) where {B} = print(io, "PhantomPartitionData{$B}($B blocks)")
Base.show(io :: Base.IO, :: PhantomPartitionInfo{B}) where {B} = print(io, "PhantomPartitionInfo{$B}($B blocks)")

# MIME-specific representation (three-argument show)
function Base.show(io :: Base.IO, :: MIME"text/plain", data :: PhantomPartitionData{B}) where {B}
    printstyled(io, "PhantomPartitionData{$B}"; bold = true, color = :cyan)
    _show_partition_blocks(io, data.metadata)
    return nothing
end

function Base.show(io :: Base.IO, :: MIME"text/plain", partition :: PhantomPartitionInfo{B}) where {B}
    printstyled(io, "PhantomPartitionInfo{$B}"; bold = true, color = :cyan)
    _show_partition_blocks(io, partition)
    B == 0 && print(io, " (no blocks)")
    return nothing
end

# Core function of MIME-specific `show`
function _show_partition_blocks(io :: Base.IO, partition :: PhantomPartitionInfo, dtypes = nothing; indent :: String = "  ")
    for (b, block) in enumerate(partition.blocks)
        println(io)
        println(io)
        printstyled(io, indent, "Block $b"; bold = true, color = :yellow)
        print(io, ": ", block.npart, " particles, ", length(block.columns),
            " singles, ", length(block.column_groups), " groups")
        _show_block_columns(io, block, dtypes; indent = indent * "  ")
    end
    return nothing
end


#########################################################################################################################################################################
#########################################################################################################################################################################
#########################################################################################################################################################################