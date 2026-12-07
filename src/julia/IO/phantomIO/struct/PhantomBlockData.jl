#########################################################################################################################################################################
######################################################################## Definition of Structure ########################################################################
#########################################################################################################################################################################

"""
    PhantomBlockData{S,R}

Particle data and associated metadata for a single block in a Phantom binary dump file.

# Type Parameters
- `S`: Number of individual columns in the block.
- `R`: Number of column groups in the block.

# Fields
- `columns :: NTuple{S,Vector}`: Particle data vectors for the individual columns.
- `column_groups :: NTuple{R,Tuple}`: Tuples of particle data vectors for the column groups.
- `metadata :: PhantomBlockInfo{S,R}`: Metadata describing the block and its columns.

# Notes
- Each column group may contain vectors with different element types.
- The constructor requires `dtypes`, the datatype tuple returned by `phantom_dtypes(file)`.
- Column datatypes, vector lengths, and group sizes are validated during construction.
"""
struct PhantomBlockData{S, R}
    columns       :: NTuple{S, Vector}
    column_groups :: NTuple{R, Tuple}
    metadata      :: PhantomBlockInfo{S, R}

    # Constructor with verification
    function PhantomBlockData(metadata :: PhantomBlockInfo{S, R}, columns :: NTuple{S, Vector},
        column_groups :: NTuple{R, Tuple}, dtypes :: Tuple) where {S, R}

        # Verify the datatypes and lengths of individual column vectors
        for (column, values) in zip(metadata.columns, columns)
            _validate_column_vector(values, column.dtype_index, metadata.npart, dtypes)
        end

        # Verify the sizes, datatypes, and lengths of column groups
        for (group, vectors) in zip(metadata.column_groups, column_groups)
            length(vectors) == length(group.dtype_indices) || throw(DimensionMismatch("Column group size mismatch"))

            for (index, values) in zip(group.dtype_indices, vectors)
                _validate_column_vector(values, index, metadata.npart, dtypes)
            end
        end

        # Return the structure
        return new{S, R}(columns, column_groups, metadata)
    end
end

#########################################################################################################################################################################
############################################################################ Helper Functions ###########################################################################
#########################################################################################################################################################################

# Verify that a column vector has the expected datatype and particle count.
function _validate_column_vector(values, dtype_index, npart, dtypes)
    T = dtypes[Int(dtype_index)]
    values isa Vector{T} || throw(ArgumentError("Column requires a Vector{$T}"))
    length(values) == npart || throw(DimensionMismatch("Column length does not match npart"))
    return nothing
end

# Validate the datatypes and lengths of all individual and grouped column vectors.
function _validate_block_vectors(data :: PhantomBlockData, dtypes)
    info = data.metadata
    for (column, values) in zip(info.columns, data.columns)
        _validate_column_vector(values, column.dtype_index, info.npart, dtypes)
    end
    for (group, vectors) in zip(info.column_groups, data.column_groups)
        for (index, values) in zip(group.dtype_indices, vectors)
            _validate_column_vector(values, index, info.npart, dtypes)
        end
    end
    return nothing
end

# Retrieve an individual column vector or a component vector from a column group.
_column_vector(data :: PhantomBlockData, location :: Tuple{Int, Int}) = location[1] == 0 ? data.columns[location[2]] : data.column_groups[location[1]][location[2]]


#########################################################################################################################################################################
#########################################################################################################################################################################
#########################################################################################################################################################################