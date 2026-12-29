local utils = require "lvim.utils"
local helpers = require "tests.lvim.helpers"
local spy = require "luassert.spy"

describe("lsp workflow", function()
  before_each(function()
    vim.cmd [[
     let v:errmsg = ""
      let v:errors = []
    ]]
  end)

  after_each(function()
    local errmsg = vim.fn.eval "v:errmsg"
    local exception = vim.fn.eval "v:exception"
    local errors = vim.fn.eval "v:errors"
    assert.equal("", errmsg)
    assert.equal("", exception)
    assert.True(vim.tbl_isempty(errors))
  end)

  lvim.lsp.templates_dir = join_paths(get_cache_dir(), "artifacts")
  vim.go.loadplugins = true
  local plugins = require "lvim.plugins"
  require("lvim.plugin-loader").load { plugins, lvim.plugins }

  -- trigger loading event manually for mason
  vim.api.nvim_exec_autocmds("User", { pattern = "FileOpened" })

  it("should be able to delete ftplugin templates", function()
    if utils.is_directory(lvim.lsp.templates_dir) then
      vim.fn.delete(lvim.lsp.templates_dir, "rf")
      vim.wait(100)
    end
    assert.False(utils.is_directory(lvim.lsp.templates_dir))
  end)

  it("should be able to generate ftplugin templates", function()
    if utils.is_directory(lvim.lsp.templates_dir) then
      vim.fn.delete(lvim.lsp.templates_dir, "rf")
      vim.wait(100)
    end

    require("lvim.lsp").setup()
    vim.wait(500)

    local template_files = vim.fn.glob(lvim.lsp.templates_dir .. "/*.lua", 1, 1)
    assert.False(vim.tbl_isempty(template_files))
  end)

  it("should get filetypes from current Neovim LSP configurations", function()
    assert.True(vim.tbl_contains(require("lvim.lsp.utils").get_supported_filetypes "lua_ls", "lua"))
  end)

  it("should not include blacklisted servers in the generated templates", function()
    require("lvim.lsp").setup()

    for _, server_name in ipairs(lvim.lsp.automatic_configuration.skipped_servers) do
      local setup_cmd = string.format([[require("lvim.lsp.manager").setup(%q)]], server_name)
      local _, stdout, _ = helpers.search_file(lvim.lsp.templates_dir, setup_cmd)
      assert.True(vim.tbl_isempty(stdout))
    end
  end)

  it("should not duplicate servers in a generated template", function()
    require("lvim.lsp").setup()
    vim.wait(500)

    local template_files = vim.fn.glob(lvim.lsp.templates_dir .. "/*.lua", 1, 1)
    for _, file in ipairs(template_files) do
      local servers = {}
      for entry in io.lines(file) do
        local server_name = entry:match [[.*setup%("(.*)"%)]]
        if server_name then
          assert.is_nil(servers[server_name], string.format("duplicate %s in %s", server_name, file))
          servers[server_name] = true
        end
      end
    end
  end)

  it("should not attempt to re-generate ftplugin templates", function()
    local s = spy.on(require "lvim.lsp.templates", "generate_templates")

    require("lvim.lsp").setup()
    assert.spy(s):was_not_called()
    s:revert()
  end)
end)
