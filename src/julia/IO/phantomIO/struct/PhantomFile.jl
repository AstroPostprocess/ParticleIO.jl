#########################################################################################################################################################################
######################################################################## Definition of Structure ########################################################################
#########################################################################################################################################################################

"""
    PhantomFile{P,B,S,R,TI,TF}

Indexed metadata for a Phantom binary dump file, including global headers, partition and block structures, and byte offsets for deferred particle-data access.

# Type Parameters
- `P`: Number of partitions in the file.
- `B`: Number of blocks per partition.
- `S`: Tuple of individual column counts for each block.
- `R`: Tuple of column group counts for each block.
- `TI`: Default integer type (`Int32` or `Int64`).
- `TF`: Default floating-point type (`Float32` or `Float64`).

# Fields
- `filename :: String`: Source file path used for deferred particle-data loading.
- `file_identifier :: String`: Original file identifier, including whitespace padding.
- `file_tags :: Vector{Symbol}`: Ordered physics tags associated with the file.
- `headers :: PhantomHeaders{TI,TF}`: Metadata for the eight global-header datatype groups.
- `sections :: PhantomSectionOffsets{P}`: Absolute byte offsets of the file sections and partitions.
- `partitions :: NTuple{P,PhantomPartitionInfo{B}}`: Metadata for the partitions and their particle blocks.

# Notes
- Particle values are stored separately in `PhantomData` and can be loaded using `read_data(file)`.
- Corresponding blocks across partitions must share the same column names, groups, and datatypes.
- `TI` and `TF` specify only the default datatype groups. Use `phantom_dtypes(file)` to resolve the actual column datatypes.
- The struct is immutable, but `file_tags` and the vectors within `headers` remain mutable.
"""
struct PhantomFile{P, B, S, R, TI <: _PHANTOM_INT_TYPE, TF <: _PHANTOM_REAL_TYPE}
    filename        :: String
    file_identifier :: String
    file_tags       :: Vector{Symbol}
    headers         :: PhantomHeaders{TI, TF}
    sections        :: PhantomSectionOffsets{P}
    partitions      :: NTuple{P, PhantomPartitionInfo{B}}

    # Constructor with verification
    function PhantomFile{P, B, S, R, TI, TF}(filename :: String, identifier :: String, headers :: PhantomHeaders{TI, TF}, sections :: PhantomSectionOffsets{P}, partitions :: NTuple{P, PhantomPartitionInfo{B}}; file_tags :: Vector{Symbol} = Symbol[]) where {P, B, S, R, TI <: _PHANTOM_INT_TYPE, TF <: _PHANTOM_REAL_TYPE}
        # Partition count verification
        P > 0 || throw(ArgumentError("At least one partition is required"))

        # Column count tuple verification
        S isa Tuple && R isa Tuple || throw(ArgumentError("S and R must be tuples"))
        length(S) == length(R) == B || throw(DimensionMismatch("Block counts do not match S and R"))
        all(n -> n isa Int && n >= 0, (S..., R...)) || throw(ArgumentError("Invalid column counts"))

        # Reference schema from the first partition
        reference = first(partitions)

        # Block column counts and schema consistency verification
        for partition in partitions, b in 1:B
            block = partition.blocks[b]

            # Individual column and group count verification
            length(block.columns) == S[b] && length(block.column_groups) == R[b] ||
                throw(DimensionMismatch("Partition single/group counts do not match S and R"))

            # Column names and datatype consistency across partitions
            expected = reference.blocks[b]
            map(c -> (c.name, c.dtype_index), block.columns) == map(c -> (c.name, c.dtype_index), expected.columns) &&
                map(g -> (g.name, g.dtype_indices), block.column_groups) == map(g -> (g.name, g.dtype_indices), expected.column_groups) ||
                throw(ArgumentError("Corresponding partition blocks must share names, group sizes, and datatypes"))
        end

        # Return the structure
        return new{P, B, S, R, TI, TF}(filename, identifier, file_tags, headers, sections, partitions)
    end
end


#########################################################################################################################################################################
############################################################################## Constructors #############################################################################
#########################################################################################################################################################################

"""
    PhantomFile(filename :: String, identifier :: String, headers :: PhantomHeaders{TI, TF}, sections :: PhantomSectionOffsets{P}, partitions :: NTuple{P, PhantomPartitionInfo{B}}; file_tags=Symbol[])

Construct a file index from existing metadata without opening or reading a file.

# Parameters
- `filename :: String` : Source path for subsequent particle-data reads.
- `identifier :: String` : File identifier to store.
- `headers :: PhantomHeaders{TI, TF}` : Typed global-header groups.
- `sections :: PhantomSectionOffsets{P}` : Global and per-partition byte offsets.
- `partitions :: NTuple{P, PhantomPartitionInfo{B}}` : Ordered block and column metadata.
- `file_tags :: Vector{Symbol}` : Optional physics tags; not inferred from the identifier or other metadata.

# Returns
- `PhantomFile{P, B, S, R, TI, TF}` : Index with `S` and `R` inferred from the first partition.

# Notes
Every partition must have the same per-block column counts. Metadata are retained without
deep copying; this constructor does not verify that offsets or header values describe the source file.
"""
function PhantomFile(filename :: String, identifier :: String, headers :: PhantomHeaders{TI, TF}, sections :: PhantomSectionOffsets{P}, partitions :: NTuple{P, PhantomPartitionInfo{B}}; file_tags :: Vector{Symbol} = Symbol[]) where {P, B, TI <: _PHANTOM_INT_TYPE, TF <: _PHANTOM_REAL_TYPE}
    P > 0 || throw(ArgumentError("At least one partition is required"))
    singles = map(block -> length(block.columns), first(partitions).blocks)
    groups = map(block -> length(block.column_groups), first(partitions).blocks)
    return PhantomFile{P, B, singles, groups, TI, TF}(filename, identifier, headers, sections, partitions; file_tags)
end

"""
    PhantomFile(filename::AbstractString)

Open and index a Phantom native binary dump file without loading its particle-array values.

The constructor validates the capture pattern and Fortran record tags, reads the file identifier and typed global
headers, and records the name, datatype, and data offset of every particle column. The file is closed before the
constructed object is returned. Physics tags are parsed from the identifier without changing its raw bytes.

# Parameters
- `filename::AbstractString`: Path of the Phantom dump file to index.

# Returns
- `PhantomFile{P, B, S, R, TI, TF}`: Indexed metadata with structure and default datatypes inferred from the file.

# Examples
```julia
file = PhantomFile("test/testinput/testdumpfile_00000")
file.file_identifier
file.partitions[1].blocks[1].columns
data = read_data(file)
data.partitions[1].blocks[1].columns[1]
```

# Notes
Particle-array values are not loaded by this constructor. Each `PhantomColumnInfo.data_record_offset` can be used for
selective or deferred loading.
The global-header parameter `nblocks` supplies `P`; if absent, one partition is assumed.
The total array-block count must be divisible by `P`, and all partitions must agree on single and repeated-column schemas.
"""
function PhantomFile(filename :: AbstractString)
    filename_string = String(filename)
    io = open(filename_string, "r")

    try
        # Detect the default integer and real datatypes
        TI, TF = _read_phantom_datatype(io)

        # Continue construction behind a function barrier specialized for TI and TF
        return _build_phantom_file(io, filename_string, TI, TF)
    finally
        close(io)
    end
end

#########################################################################################################################################################################
############################################################################ Helper Functions ###########################################################################
#########################################################################################################################################################################

"""
    phantom_dtypes(file::PhantomFile)
    phantom_dtypes(::Type{TI}, ::Type{TF})

Return the eight datatypes used by the typed header and particle-array blocks in a Phantom dump file.

The first and sixth entries are the default integer and real datatypes detected from the file capture pattern. The
remaining entries correspond to the explicit-width datatypes defined by the Phantom binary format.

# Parameters
- `file::PhantomFile`: Indexed Phantom file containing the detected default datatypes.
- `TI::Type`: Default integer datatype, either `Int32` or `Int64`.
- `TF::Type`: Default real datatype, either `Float32` or `Float64`.

# Returns
- `Tuple`: Datatypes in the order `(TI, Int8, Int16, Int32, Int64, TF, Float32, Float64)`.

# Notes
The tuple order matches `PhantomBlockInfo.array_counts` and `PhantomColumnInfo.dtype_index`.
"""
@inline phantom_dtypes(:: PhantomFile{P, B, S, R, TI, TF}) where {P, B, S, R, TI <: _PHANTOM_INT_TYPE, TF <: _PHANTOM_REAL_TYPE} = (
    TI,
    Int8,
    Int16,
    Int32,
    Int64,
    TF,
    Float32,
    Float64,
)

@inline phantom_dtypes(:: Type{TI}, :: Type{TF}) where {TI <: _PHANTOM_INT_TYPE, TF <: _PHANTOM_REAL_TYPE} = (
    TI,
    Int8,
    Int16,
    Int32,
    Int64,
    TF,
    Float32,
    Float64,
)



# Build indexed Phantom file metadata after detecting the default datatypes.
function _build_phantom_file(io :: Base.IO, filename :: String, :: Type{TI}, :: Type{TF}) where {TI <: _PHANTOM_INT_TYPE, TF <: _PHANTOM_REAL_TYPE}
    # Capture pattern always starts at the beginning of the file
    capture_pattern_offset = Int64(0)

    # The datatype record has already been read by _read_phantom_datatype
    ## Bytes consumed: 8 + 4sizeof(TI) + sizeof(TF)
    ## Current offset: 8 + 4sizeof(TI) + sizeof(TF)

    # Read the 100 character file identifier
    file_identifier_offset = Int64(position(io))
    ## +108
    file_identifier = _read_file_identifier(io, file_identifier_offset)

    # Read the 8 typed global header blocks
    global_header_offset = Int64(position(io))
    header_keys, header_data = _read_global_header(
        io,
        global_header_offset,
        TI,
        TF,
    )

    headers = PhantomHeaders{TI, TF}(
        PhantomHeader{TI}(header_keys[1], header_data[1]),
        PhantomHeader{Int8}(header_keys[2], header_data[2]),
        PhantomHeader{Int16}(header_keys[3], header_data[3]),
        PhantomHeader{Int32}(header_keys[4], header_data[4]),
        PhantomHeader{Int64}(header_keys[5], header_data[5]),
        PhantomHeader{TF}(header_keys[6], header_data[6]),
        PhantomHeader{Float32}(header_keys[7], header_data[7]),
        PhantomHeader{Float64}(header_keys[8], header_data[8]),
    )

    # One total array-block count precedes all partitions.
    buffer = Int32[0]
    _read_fortran_block!(io, buffer)
    total_blocks = Int(buffer[1])
    0 <= total_blocks <= 1_000_000 || throw(ArgumentError("Invalid total array-block count: $total_blocks"))
    npartitions = _phantom_partition_count(headers)
    total_blocks % npartitions == 0 || throw(ArgumentError("Array-block count is not divisible by partition count"))
    blocks_per_partition = div(total_blocks, npartitions)
    return _index_phantom_partitions(io, filename, file_identifier, headers,
                                    capture_pattern_offset, file_identifier_offset, global_header_offset,
                                    blocks_per_partition, Val(npartitions))
end


# Determine the partition count from the `nblocks` header, defaulting to one if absent.
function _phantom_partition_count(headers :: PhantomHeaders)
    nblocks = nothing

    # Search for the `nblocks` entry across all datatype groups
    for field in fieldnames(typeof(headers))
        header = getfield(headers, field)

        # Find the partition count among individual header entries
        for (key, value) in zip(header.keys, header.content)
            strip(key) == "nblocks" || continue
            isnothing(nblocks) || throw(ArgumentError("Ambiguous nblocks header"))
            nblocks = value
        end

        # Reject `nblocks` stored as a repeated-name group
        any(key -> strip(key) == "nblocks", header.group_keys) && throw(ArgumentError("Ambiguous nblocks header"))
    end

    # Default to one partition if `nblocks` is absent
    isnothing(nblocks) && return 1

    # Partition count verification
    nblocks isa Integer && 1 <= nblocks <= 1_000_000 || throw(ArgumentError("Invalid partition count: $nblocks"))

    # Return the partition count
    return Int(nblocks)
end

# Index partition metadata and byte offsets, then construct the PhantomFile.
function _index_phantom_partitions(
            io :: Base.IO, 
            filename :: String, 
            identifier :: String,
            headers :: PhantomHeaders{TI, TF}, 
            capture_offset :: Int64, 
            identifier_offset :: Int64,
            header_offset :: Int64, 
            blocks_per_partition :: Int, 
            :: Val{P}
) where {TI, TF, P}

    # Index the metadata and byte offsets of each partition
    indexed = ntuple(Val(P)) do _
        # Record the starting offset of the block metadata
        metadata_offset = Int64(position(io))

        # Read particle counts and datatype array counts for each block
        counts, arrays = _read_particle_block_metadata(io, metadata_offset, blocks_per_partition)

        # Record the starting offset of the particle data section
        data_offset = Int64(position(io))

        # Read column metadata and locate data records without loading particle values
        blocks = _read_particle_block_offset(io, data_offset, counts, arrays, TI, TF)

        # Return the partition metadata and its section offsets
        return PhantomPartitionInfo(Tuple(blocks)), PhantomPartitionOffsets(metadata_offset, data_offset)
    end

    # Extract the metadata of all partitions
    partitions = map(first, indexed)

    # Construct the section offset index
    sections = PhantomSectionOffsets{P}(capture_offset, identifier_offset, header_offset, map(last, indexed))

    # Return the indexed Phantom file metadata
    return PhantomFile(filename, identifier, headers, sections, partitions; file_tags = _parse_file_tags(identifier))
end

#########################################################################################################################################################################
#########################################################################################################################################################################
#########################################################################################################################################################################