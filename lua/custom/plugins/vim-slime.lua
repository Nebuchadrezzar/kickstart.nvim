return {
  -- slime (REPL integration)
  {
    'jpalardy/vim-slime',
    -- globals must be set before the plugin loads
    init = function()
      vim.g.slime_target = 'tmux'
      vim.g.slime_cell_delimiter = '# %%'
      vim.g.slime_bracketed_paste = 1
      -- with dont_ask_default, slime needs a default config or b:slime_config is never set (E121)
      vim.g.slime_default_config = { socket_name = 'default', target_pane = '{last}' }
      vim.g.slime_dont_ask_default = 1
    end,
    keys = {
      { '<leader>zc', '<cmd>SlimeConfig<cr>', desc = 'Slime Config' },
      {
        '<leader>za',
        function()
          vim.fn['slime#send_cell']()
          vim.fn.search('^' .. vim.g.slime_cell_delimiter, 'W')
        end,
        desc = 'Slime Send Cell (and jump to next)',
      },
      { '<leader>zz', '<Plug>SlimeLineSend', desc = 'Slime Send Line' },
      { '<leader>zp', '<Plug>SlimeParagraphSend', desc = 'Slime Send Paragraph' },
      { '<leader>zm', '<Plug>SlimeMotionSend', desc = 'Slime Send Motion' },
      { '<leader>zf', '<cmd>%SlimeSend<cr>', desc = 'Slime Send File' },
      { '<leader>zz', '<Plug>SlimeRegionSend', mode = 'x', desc = 'Slime Send Selection' },
    },
  },
}
