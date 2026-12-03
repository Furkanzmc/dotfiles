local script_path = debug.getinfo(1, "S").source:sub(2)
vim.opt.rtp:prepend(vim.fn.fnamemodify(script_path, ":p:h:h"))
require("vimrc.utils")

local root = vim.fn.tempname()
vim.fn.mkdir(root, "p")

for _, name in ipairs {
    "widget.cc",
    "widget.cpp",
    "widget.h",
    "cwidget.c",
    "cwidget.h",
    "pipe|name.cc",
    "pipe|name.h",
} do
    vim.fn.writefile({}, root .. "/" .. name)
end

local cpp_suffixes = { ".cpp", ".h", ".hh", ".hxx", ".cxx", ".hpp", "_p.h", "_p_p.h", ".c", ".cc" }
local c_suffixes = { ".c", ".h" }

local function swap_and_assert(from, expected, suffixes)
    vim.cmd("edit " .. vim.fn.fnameescape(root .. "/" .. from))
    vim.opt_local.suffixesadd = suffixes
    vim.opt_local.path:append(root)

    require("vimrc.cpp").swap_source_header(vim.api.nvim_get_current_buf())

    local actual = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(0), ":t")
    assert(actual == expected, "expected " .. expected .. ", got " .. actual)
end

swap_and_assert("widget.cc", "widget.h", cpp_suffixes)
swap_and_assert("widget.h", "widget.cpp", cpp_suffixes)
swap_and_assert("cwidget.c", "cwidget.h", c_suffixes)
swap_and_assert("cwidget.h", "cwidget.c", c_suffixes)
swap_and_assert("pipe|name.cc", "pipe|name.h", cpp_suffixes)

vim.fn.delete(root, "rf")
