#########################################################################################################################################################################
########################################################################## Display Functions ############################################################################
#########################################################################################################################################################################

# Compact representation (two-argument show)
Base.show(io :: Base.IO, header :: PhantomHeader{T}) where {T} = print(io, "PhantomHeader{$T}(", length(header.keys), " singles, ", length(header.group_keys), " groups)")

function Base.show(io :: Base.IO, headers :: PhantomHeaders{TI, TF}) where {TI, TF}
    n = count(field -> begin
        header = getfield(headers, field)
        !isempty(header.keys) || !isempty(header.group_keys)
    end, fieldnames(typeof(headers)))
    print(io, "PhantomHeaders{$TI, $TF}($n/8 populated datatype groups)")
end

# MIME-specific representation (three-argument show)
function Base.show(io :: Base.IO, :: MIME"text/plain", header :: PhantomHeader{T}) where {T <: _PHANTOM_TYPE}
    printstyled(io, "PhantomHeader{$T}"; bold = true, color = :cyan)
    println(io)
    _show_header_rows(io, header)
    return nothing
end

function Base.show(io :: Base.IO, :: MIME"text/plain", headers :: PhantomHeaders{TI, TF}) where {TI <: _PHANTOM_INT_TYPE, TF <: _PHANTOM_REAL_TYPE}
    printstyled(io, "PhantomHeaders{$TI, $TF}"; bold = true, color = :cyan)
    index_width = maximum(fieldnames(typeof(headers))) do field
        header = getfield(headers, field)
        max(1, ndigits(max(length(header.keys), length(header.group_keys))))
    end
    for field in fieldnames(typeof(headers))
        header = getfield(headers, field)
        println(io)
        println(io)
        printstyled(io, String(field), " (", string(eltype(header.content)), ")"; bold = true, color = :cyan)
        println(io)
        _show_header_rows(io, header; index_width = index_width)
    end
    return nothing
end


# Core function of MIME-specific `show`
function _show_header_rows(io :: Base.IO, header :: PhantomHeader;
    index_width :: Int = max(1, ndigits(max(length(header.keys), length(header.group_keys)))))
    for (label, keys, values, color) in (("content", header.keys, header.content, :blue),
                                       ("group_content", header.group_keys, header.group_content, :magenta))
        label == "group_content" && println(io)
        printstyled(io, "  ", label; bold = true, color = color)
        isempty(keys) && print(io, " (empty)")
        for (i, key) in enumerate(keys)
            println(io)
            print(io, "    ", lpad(string(i), index_width), "  ")
            printstyled(io, rpad(strip(key), 16); color = :green)
            print(io, "  ")
            show(io, values[i])
        end
    end
    return nothing
end



#########################################################################################################################################################################
#########################################################################################################################################################################
#########################################################################################################################################################################