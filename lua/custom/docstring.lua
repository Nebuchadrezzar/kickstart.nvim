-- Python docstring text object for mini.ai (registered as `d` in init.lua):
--   id  the summary and description: the text lines up to the first Google-style section (`Args:`, `Returns:`, ...),
--       without a line that holds only the opening or closing quotes. Sections are left out because `gw` would join
--       their indented items into one line.
--   ad  the whole docstring, quotes and sections included
-- Both are linewise and pick the docstring of the function, class or module the cursor is in, so `gwid` re-wraps
-- it to 'textwidth' from anywhere in the function. (`gq` doesn't wrap: with an LSP attached, 'formatexpr' sends it
-- to ruff's range formatting, which leaves docstring text alone. `gw` ignores 'formatexpr'.)
local M = {}

local OWNERS = { function_definition = true, class_definition = true, module = true }

-- Google-style section headings, as listed by Sphinx's napoleon extension (pyproject.toml sets ruff's pydocstyle
-- convention to "google").
local SECTIONS = {}
for _, name in ipairs {
  'Args', 'Arguments', 'Attention', 'Attributes', 'Caution', 'Danger', 'Error', 'Example', 'Examples', 'Hint',
  'Important', 'Keyword Args', 'Keyword Arguments', 'Methods', 'Note', 'Notes', 'Other Parameters', 'Parameters',
  'Return', 'Returns', 'Raise', 'Raises', 'References', 'See Also', 'Tip', 'Todo', 'Warning', 'Warnings', 'Warns',
  'Yield', 'Yields',
} do
  SECTIONS[name] = true
end

local function is_section_heading(lnum)
  local name = vim.fn.getline(lnum):match '^%s*([%a ]-):%s*$'
  return name ~= nil and SECTIONS[name] == true
end

--- The docstring (a `string` node) of a function, class or module node, or nil when it has none.
local function docstring_of(owner)
  local body = owner:type() == 'module' and owner or owner:field('body')[1]
  if not body then return nil end
  for child in body:iter_children() do
    if child:named() and child:type() ~= 'comment' then
      -- The first statement is the docstring only when it is a lone string literal.
      local expr = child:type() == 'expression_statement' and child:named_child_count() == 1 and child:named_child(0)
      return expr and expr:type() == 'string' and expr or nil
    end
  end
end

--- The innermost function, class or module around the cursor. On a decorator, the decorated definition.
local function owner_at_cursor()
  local parser = vim.treesitter.get_parser(0, nil, { error = false })
  if not parser then return nil end
  -- Neovim parses large files in the background, so the tree may not exist yet (get_node would return nil).
  parser:parse()
  local node = vim.treesitter.get_node { ignore_injections = true }
  while node do
    if node:type() == 'decorated_definition' then return node:field('definition')[1] end
    if OWNERS[node:type()] then return node end
    node = node:parent()
  end
end

--- mini.ai custom textobject: one linewise region, or nil (mini.ai then reports that none was found).
function M.textobject(ai_type)
  local owner = owner_at_cursor()
  local doc = owner and docstring_of(owner)
  if not doc then return nil end

  local srow, _, erow = doc:range() -- 0-based, end row inclusive
  local first, last = srow + 1, erow + 1
  if ai_type == 'i' then
    local quotes_only = function(lnum) return vim.fn.getline(lnum):match '^%s*[rRuU]?["\']["\']["\']%s*$' ~= nil end
    if quotes_only(first) then first = first + 1 end
    if last > first and quotes_only(last) then last = last - 1 end
    -- Stop before the first section, and drop the blank lines in front of it.
    for lnum = first + 1, last do
      if is_section_heading(lnum) then
        last = lnum - 1
        break
      end
    end
    while last > first and vim.fn.getline(last):match '^%s*$' do
      last = last - 1
    end
    if first > last then return nil end
  end
  return {
    from = { line = first, col = 1 },
    to = { line = last, col = math.max(#vim.fn.getline(last), 1) },
    vis_mode = 'V',
  }
end

return M
