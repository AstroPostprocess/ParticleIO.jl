#########################################################################################################################################################################
########################################################################### Helper functions ############################################################################
#########################################################################################################################################################################

# Read the 100-byte Phantom file identifier record at `byte_offset`.
@inline function _read_file_identifier(io :: Base.IO, byte_offset :: Integer)
    # Allocate buffer for data
    buffer = Vector{UInt8}(undef, 0)

    # Move the cursor to the position
    seek(io, byte_offset)

    # Read the 100 byte file identifier
    ## +108
    resize!(buffer, 100)
    _read_fortran_block!(io, buffer)

    # Transfer the buffer into a string without removing whitespace
    file_identifier = String(buffer)

    ## Bytes consumed: 108
    ## Current offset: byte_offset + 108
    return file_identifier
end

# Parse the parenthesized physics tags, preserving case and order; malformed or absent lists are empty.
function _parse_file_tags(identifier :: AbstractString)
    matched = match(r"^[^()\r\n]*\(([^()\r\n]*)\)(?:\s*:|\s*$)", identifier)
    isnothing(matched) && return Symbol[]
    names = strip.(split(matched.captures[1], '+'; keepempty = true))
    any(name -> isempty(name) || any(iscntrl, name), names) && return Symbol[]
    return Symbol.(names)
end

#########################################################################################################################################################################
#########################################################################################################################################################################
#########################################################################################################################################################################
