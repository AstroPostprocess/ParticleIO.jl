#########################################################################################################################################################################
######################################################################## Definition of Structure ########################################################################
#########################################################################################################################################################################

"""
    PhantomSectionOffsets{N}

Absolute byte offsets of the sections in a Phantom binary dump file.

# Type Parameters
- `N`: Number of partitions in the file.

# Fields
- `capture_pattern :: Int64`: Byte offset of the capture pattern.
- `file_identifier :: Int64`: Byte offset of the file identifier.
- `global_header :: Int64`: Byte offset of the global header.
- `partitions :: NTuple{N,PhantomPartitionOffsets}`: Byte offsets of the block metadata and particle data sections for each partition.
"""
struct PhantomSectionOffsets{N}
    capture_pattern         :: Int64
    file_identifier         :: Int64
    global_header           :: Int64
    partitions              :: NTuple{N, PhantomPartitionOffsets}
end

#########################################################################################################################################################################
#########################################################################################################################################################################
#########################################################################################################################################################################