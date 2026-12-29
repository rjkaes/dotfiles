local parsers = {
    'bash', 'c_sharp', 'css', 'git_config', 'gitattributes',
    'gitcommit', 'git_rebase', 'gitignore', 'html', 'javascript',
    'json', 'lua', 'markdown', 'markdown_inline', 'python',
    'regex', 'ruby', 'rust', 'sql', 'tsx', 'typescript', 'vim',
    'vimdoc', 'yaml',
}

return {
    -- Parsers and queries; does not support lazy-loading.
    {
        'nvim-treesitter/nvim-treesitter',
        branch = 'main',
        lazy = false,
        build = ':TSUpdate',
        config = function()
            require('nvim-treesitter').install(parsers)

            vim.api.nvim_create_autocmd('FileType', {
                group = vim.api.nvim_create_augroup('user_treesitter', { clear = true }),
                callback = function(args)
                    -- throws for filetypes without a parser
                    pcall(vim.treesitter.start, args.buf)
                end,
            })
        end,
    },

    -- Endwise: auto-insert `end` in Ruby, Lua, etc.
    {
        'RRethy/nvim-treesitter-endwise',
        event = 'InsertEnter',
    },

    -- Textobjects: select/move/swap functions, classes, parameters.
    {
        'nvim-treesitter/nvim-treesitter-textobjects',
        branch = 'main',
        event = 'VeryLazy',
    },

    -- Folding with virtual text.
    {
        'kevinhwang91/nvim-ufo',
        event = { 'BufReadPost', 'BufNewFile' },
        dependencies = { 'kevinhwang91/promise-async' },
        opts = {
            provider_selector = function(bufnr, filetype, buftype)
                return { 'treesitter', 'indent' }
            end,
            fold_virt_text_handler = function(virtText, lnum, endLnum, width, truncate)
                local newVirtText = {}
                local suffix = (' 󰁂 %d '):format(endLnum - lnum)
                local sufWidth = vim.fn.strdisplaywidth(suffix)
                local targetWidth = width - sufWidth
                local curWidth = 0
                for _, chunk in ipairs(virtText) do
                    local chunkText = chunk[1]
                    local chunkWidth = vim.fn.strdisplaywidth(chunkText)
                    if targetWidth > curWidth + chunkWidth then
                        table.insert(newVirtText, chunk)
                    else
                        chunkText = truncate(chunkText, targetWidth - curWidth)
                        local hlGroup = chunk[2]
                        table.insert(newVirtText, { chunkText, hlGroup })
                        chunkWidth = vim.fn.strdisplaywidth(chunkText)
                        -- str width returned from truncate() may less than 2nd argument, need padding
                        if curWidth + chunkWidth < targetWidth then
                            suffix = suffix .. (' '):rep(targetWidth - curWidth - chunkWidth)
                        end
                        break
                    end
                    curWidth = curWidth + chunkWidth
                end
                table.insert(newVirtText, { suffix, 'MoreMsg' })
                return newVirtText
            end,
        },
        init = function()
            vim.opt.foldlevel = 99
            vim.opt.foldlevelstart = 99
            vim.opt.foldenable = true

            vim.keymap.set('n', 'zR', function() require('ufo').openAllFolds() end)
            vim.keymap.set('n', 'zM', function() require('ufo').closeAllFolds() end)
        end,
    },
}
