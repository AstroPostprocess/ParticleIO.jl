#########################################################################################################################################################################
########################################################################### Helper functions ############################################################################
#########################################################################################################################################################################

# Generate a Phantom identifier with the ParticleIO version and timestamp.
function _particleio_file_identifier(file_tags :: Vector{Symbol} = Symbol[])
    names = String.(file_tags)
    for name in names
        !isempty(name) && strip(name) == name &&
            !any(c -> c in ('+', '(', ')') || iscntrl(c), name) ||
            throw(ArgumentError("Invalid file tag: $(repr(name))"))
    end
    tags = isempty(names) ? "" : " (" * join(names, '+') * ")"
    timestamp = Dates.format(Dates.now(), "dd/mm/yyyy HH:MM:SS.s")
    identifier = "FT:Phantom:ParticleIO:$(ParticleIO.version())$tags: $timestamp"
    ncodeunits(identifier) <= 100 || throw(ArgumentError("File identifier exceeds 100 bytes"))
    return identifier
end

# Write the file identifier as a space-padded 100-byte record at the specified offset.
@inline function _write_file_identifier(io :: Base.IO, byte_offset :: Integer, content :: String)
    # Encode the file identifier as bytes
    content_bytes = codeunits(content)
    nbytes = length(content_bytes)
    nbytes <= 100 || throw(ArgumentError("File identifier exceeds 100 bytes"))

    # Allocate a 100 byte buffer padded with spaces
    buffer = fill(UInt8(' '), 100)
    copyto!(buffer, 1, content_bytes, 1, nbytes)

    # Move the cursor to the position
    seek(io, byte_offset)

    # Write the 100 byte file identifier
    ## +108
    _write_fortran_block(io, buffer)

    ## Bytes consumed: 108
    ## Current offset: byte_offset + 108
    return nothing
end

#########################################################################################################################################################################
#########################################################################################################################################################################
#########################################################################################################################################################################
