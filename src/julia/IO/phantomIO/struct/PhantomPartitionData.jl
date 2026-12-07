#########################################################################################################################################################################
######################################################################## Definition of Structure ########################################################################
#########################################################################################################################################################################

"""
    PhantomPartitionData{B}

Particle data and associated metadata for a single partition in a Phantom binary dump file.

# Type Parameters
- `B`: Number of particle blocks in the partition.

# Fields
- `blocks :: NTuple{B,PhantomBlockData}`: Particle data for each block in the partition.
- `metadata :: PhantomPartitionInfo{B}`: Metadata for the partition and its particle blocks.

# Notes
Each block must share the corresponding metadata stored in `metadata.blocks`.
"""
struct PhantomPartitionData{B}
    blocks   :: NTuple{B, PhantomBlockData}
    metadata :: PhantomPartitionInfo{B}

    # Constructor with verification
    function PhantomPartitionData(metadata :: PhantomPartitionInfo{B}, blocks :: NTuple{B, PhantomBlockData}) where {B}
        # Verify that each block shares the corresponding metadata object
        all(i -> blocks[i].metadata === metadata.blocks[i], 1:B) || throw(ArgumentError("Block data must share the corresponding partition metadata"))
        return new{B}(blocks, metadata)
    end
end

#########################################################################################################################################################################
#########################################################################################################################################################################
#########################################################################################################################################################################