#########################################################################################################################################################################
######################################################################## Definition of Structure ########################################################################
#########################################################################################################################################################################

"""
    PhantomData{P,B,S,R,F}

Particle data and associated file metadata for a Phantom binary dump file.

# Type Parameters
- `P`: Number of partitions in the file.
- `B`: Number of particle blocks per partition.
- `S`: Tuple of individual column counts for each block.
- `R`: Tuple of column group counts for each block.
- `F`: Concrete `PhantomFile{P,B,S,R}` type storing the file metadata.

# Fields
- `partitions :: NTuple{P,PhantomPartitionData{B}}`: Particle data for each partition in the file.
- `metadata :: F`: Associated file metadata, including headers, block information, and byte offsets.

# Notes
- Each partition must share the corresponding metadata stored in `metadata.partitions`.
- Column datatypes and vector lengths are validated during construction.
"""
struct PhantomData{P, B, S, R, F <: PhantomFile{P, B, S, R}}
    partitions :: NTuple{P, PhantomPartitionData{B}}
    metadata   :: F

    # Constructor with verification
    function PhantomData(file :: F, partitions :: NTuple{P, PhantomPartitionData{B}}) where {P, B, S, R, F <: PhantomFile{P, B, S, R}}
        # Retrieve the datatypes defined by the file metadata
        dtypes = phantom_dtypes(file)

        # Verify partition metadata and particle data
        for (partition, info) in zip(partitions, file.partitions)
            # Verify that each partition shares the corresponding metadata
            partition.metadata === info || throw(ArgumentError("Partition data must share the corresponding file metadata"))

            # Verify the datatypes and lengths of all block column vectors
            for block in partition.blocks
                _validate_block_vectors(block, dtypes)
            end
        end

        # Return the structure
        return new{P, B, S, R, F}(partitions, file)
    end

end

#########################################################################################################################################################################
############################################################################## Constructors #############################################################################
#########################################################################################################################################################################



"""
    PhantomData(file::PhantomFile, partitions::Tuple)
    PhantomData(file::PhantomFile)

Construct a hierarchical particle data container sharing the associated file, partition, and block metadata.

The two-argument constructor accepts existing particle data, while the one-argument constructor loads particle data through `read_data(file)`.

# Parameters
- `file :: PhantomFile`: File metadata describing the particle data structure.
- `partitions :: Tuple`: Particle data for each partition, including its blocks and columns.

# Returns
- `PhantomData`: Particle data container with the associated file metadata.

# Notes
- Individual columns can be accessed through `data.partitions[p].blocks[b].columns[c]`.
- Column groups can be accessed through `data.partitions[p].blocks[b].column_groups[g][i]`.
- Use `allocate_dest(file)` to allocate destination vectors for repeated loading with `read_data!(dests, file)`.
"""
PhantomData(file :: PhantomFile) = read_data(file)

#########################################################################################################################################################################
#########################################################################################################################################################################
#########################################################################################################################################################################