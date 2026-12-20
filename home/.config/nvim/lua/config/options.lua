-- Chargé avant lazy.nvim. Les options par défaut de LazyVim:
-- https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua

local opt = vim.opt
local o = vim.o

o.shiftwidth = 4
o.tabstop = 4
o.softtabstop = -1 -- suit shiftwidth

-- numéros absolus, <leader>uL pour basculer
o.relativenumber = false

opt.colorcolumn = "80"

opt.listchars = { tab = "» ", trail = "·", nbsp = "␣" }

vim.filetype.add { extension = { mdx = "mdx" } }
vim.treesitter.language.register("markdown", "mdx")
