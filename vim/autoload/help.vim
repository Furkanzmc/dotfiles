function! s:url_encode(str)
    return substitute(a:str, '[^a-zA-Z0-9_.~-]', '\=printf("%%%02X", char2nr(submatch(0)))', 'g')
endfunction

function! help#search_docs_visual()
    let l:save_reg = getreg('v')
    let l:save_regtype = getregtype('v')
    try
        noautocmd normal! gv"vy
        let l:query = trim(substitute(getreg('v'), '\_s\+', ' ', 'g'))
    finally
        call setreg('v', l:save_reg, l:save_regtype)
    endtry

    if !empty(l:query)
        call help#search_docs(l:query)
    endif
endfunction

function! help#search_docs(...)
    let wordUnderCursor = a:0 > 0 ? a:1 : expand('<cword>')
    let filetype = &filetype
    if (filetype == 'qml')
        let helpLink = 'doc.qt.io'
        " Add QML suffix to improve the search. Sometimes we may hit reults
        " for C++ class with the same name.
        let wordUnderCursor .= ' QML'
    elseif (filetype == 'vim')
        execute 'help ' . wordUnderCursor
        return
    elseif (filetype == 'cpp')
        let helpLink = match(wordUnderCursor, 'Q') == 0 ? 'doc.qt.io' : 'en.cppreference.com'
    elseif (filetype == 'python')
        let helpLink = 'docs.python.org/3/'
    elseif (filetype == 'dart')
        let helpLink = 'api.flutter.dev'
    elseif (filetype == 'javascript')
        let helpLink = 'developer.mozilla.org/en-US/docs/Web/JavaScript/Reference'
    elseif (filetype == 'ps1')
        let helpLink = 'https://docs.microsoft.com/en-us/powershell/'
    else
        let helpLink = ''
    endif

    let encodedQuery = s:url_encode(wordUnderCursor)
    if (len(helpLink) > 0)
        let searchLink = 'https://duckduckgo.com/?q=\' . encodedQuery .  ' site:' . helpLink
    else
        let searchLink = 'https://duckduckgo.com/?q=' . encodedQuery
    endif

    if has('win32')
        call system(['explorer', searchLink])
    else
        call system(['open', searchLink])
    endif
endfunction

