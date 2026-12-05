#########################################################################################################################################################################
######################################################################## Definition of Structure ########################################################################
#########################################################################################################################################################################

"""
    PhantomBlockInfo{S,R}

Metadata describing a block in a Phantom binary dump file.

# Type Parameters
- `S`: Number of individual columns in the block.
- `R`: Number of column groups in the block.

# Fields
- `npart :: Int64`: Number of particles in the block.
- `array_counts :: NTuple{8, Int32}`: Number of arrays in each of the eight datatype groups, including individual columns and components of column groups.
- `columns :: NTuple{S, PhantomColumnInfo}`: Metadata for the individual columns in the block.
- `column_groups :: NTuple{R, PhantomColumnGroupInfo}`: Metadata for the column groups in the block.
"""
struct PhantomBlockInfo{S, R}
    npart         :: Int64
    array_counts  :: NTuple{8, Int32}
    columns       :: NTuple{S, PhantomColumnInfo}
    column_groups :: NTuple{R, PhantomColumnGroupInfo}

    # Constructor with verification
    function PhantomBlockInfo(
                npart :: Integer, 
                array_counts :: NTuple{8, Int32},
                columns :: NTuple{S, PhantomColumnInfo},
                column_groups :: NTuple{R, PhantomColumnGroupInfo}
    ) where {S, R}
        # Particle count verification
        npart >= 0 || throw(ArgumentError("Negative particle count"))

        # Array count verification
        all(n -> n >= 0, array_counts) || throw(ArgumentError("Negative array count"))

        # Column and group names must be unique
        names = (map(column -> column.name, columns)..., map(group -> group.name, column_groups)...)
        allunique(names) || throw(ArgumentError("Column and group names must be unique"))

        # Group with only one column is forbidden
        all(group -> length(group.dtype_indices) >= 2, column_groups) || throw(ArgumentError("A column group must contain at least two columns"))

        # Verification for dtype_index and array_counts
        actual = zeros(Int64, 8)

        for column in columns
            1 <= column.dtype_index <= 8 || throw(ArgumentError("Invalid column datatype index"))
            actual[Int(column.dtype_index)] += 1
        end

        for group in column_groups, dtype_index in group.dtype_indices
            1 <= dtype_index <= 8 || throw(ArgumentError("Invalid group datatype index"))
            actual[Int(dtype_index)] += 1
        end

        Tuple(actual) == array_counts || throw(DimensionMismatch("Column datatype counts do not match array_counts"))

        # Return the structure
        return new{S, R}(npart, array_counts, columns, column_groups)
    end
end


#########################################################################################################################################################################
############################################################################ Helper Functions ###########################################################################
#########################################################################################################################################################################

# Group physical columns with identical names into column groups, leaving unique columns as singles.
function _group_column_metadata(columns :: Vector{PhantomColumnInfo})
    singles = PhantomColumnInfo[]
    groups  = PhantomColumnGroupInfo[]
    for (i, column) in enumerate(columns)
        any(j -> columns[j].name == column.name, 1:i-1) && continue
        matching = filter(other -> other.name == column.name, columns)
        if length(matching) == 1
            push!(singles, column)
        else
            push!(groups, PhantomColumnGroupInfo(column.name,
                Tuple(other.dtype_index for other in matching),
                Tuple(other.data_record_offset for other in matching)))
        end
    end
    return Tuple(singles), Tuple(groups)
end

# Retrieve metadata for an individual column or a component of a column group. A location is (0, single_index) or (group_index, member_index). 
function _column_info(block :: PhantomBlockInfo, location :: Tuple{Int, Int})
    g, i = location
    g == 0 && return block.columns[i]
    group = block.column_groups[g]
    return PhantomColumnInfo(group.name, group.dtype_indices[i], group.data_record_offsets[i])
end

function _physical_column_locations(block :: PhantomBlockInfo)
    # Build up (block, location) pair for `_column_info`
    locations = Tuple{Int, Int}[(0, i) for i in eachindex(block.columns)]
    for (g, group) in enumerate(block.column_groups), i in eachindex(group.dtype_indices)
        push!(locations, (g, i))
    end

    # Sort physical columns by their original offsets when valid, or by datatype group otherwise.
    offsets = map(location -> _column_info(block, location).data_record_offset, locations)
    if all(offset -> offset >= 0, offsets) && allunique(offsets)
        sort!(locations; by = location -> _column_info(block, location).data_record_offset)
    else
        # New metadata: datatype group first, then singles and groups in tuple order.
        sort!(locations; by = location -> _column_info(block, location).dtype_index, alg = Base.Sort.MergeSort)
    end

    # Verify datatype-group ordering and preserve the component order within each column group.
    issorted(map(location -> _column_info(block, location).dtype_index, locations)) || throw(ArgumentError("Column offsets conflict with Phantom datatype-group order"))
    for g in eachindex(block.column_groups)
        members = [i for (group, i) in locations if group == g]
        issorted(members) || throw(ArgumentError("Column group order conflicts with serialization order"))
    end
    return locations
end

#########################################################################################################################################################################
########################################################################## Display Functions ############################################################################
#########################################################################################################################################################################


#########################################################################################################################################################################
#########################################################################################################################################################################
#########################################################################################################################################################################