local api = vim.api

vim.cmd([[colorscheme wormbytes]])

local function color(group, attr)
    return ('#%06x'):format(api.nvim_get_hl(0, { name = group, link = false })[attr])
end

-- A function, so lualine picks up the new colors when the background changes.
local function wormbytes_statusline()
    local b = { fg = color('TabLineSel', 'fg'), bg = color('TabLineSel', 'bg') }
    local c = { fg = color('StatusLine', 'fg'), bg = color('StatusLine', 'bg') }
    local inactive = { fg = color('StatusLineNC', 'fg'), bg = color('StatusLineNC', 'bg') }

    local function mode(group)
        return { a = { fg = color('Normal', 'bg'), bg = color(group, 'fg'), gui = 'bold' }, b = b, c = c }
    end

    return {
        normal = mode('BaseKeyword'),
        insert = mode('BaseString'),
        visual = mode('BaseFunction'),
        replace = mode('BaseError'),
        command = mode('BaseType'),
        terminal = mode('BaseConstant'),
        inactive = { a = inactive, b = inactive, c = inactive },
    }
end

require('lualine').setup({
    options = {
        theme = wormbytes_statusline,
        icons_enabled = true,
        section_separators = { "", "" },
        component_separators = { "│", "│" }
    },

    sections = {
        lualine_b = {
            'diff',
            {
                'diagnostics',
                sources = { 'nvim_lsp', 'nvim_diagnostic' },
                colored = false,
            },
        },
        lualine_c = {
            {
                'filename',
                path = 1,
                shorten_target = 20,
            },
            {
                function()
                    local recording_register = vim.fn.reg_recording()
                    if recording_register == '' then
                        return ''
                    else
                        return 'Recording @' .. recording_register
                    end
                end,
                color = function() return { fg = color('BaseOperator', 'fg'), gui = 'bold' } end,
            },
        },
        lualine_x = { 'encoding', 'filetype' },
    },
})

vim.o.guicursor = ""

-- Dull the mail signature
api.nvim_set_hl(0, 'mailSignature', { link = 'Comment' })

-- Colour neotest
api.nvim_set_hl(0, 'NeotestPassed', { link = 'GitSignsAddLn' })
api.nvim_set_hl(0, 'NeotestFailed', { link = 'GitSignsAddInline' })
api.nvim_set_hl(0, 'NeotestRunning', { link = 'TroubleSignWarning' })
