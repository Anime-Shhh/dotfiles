-- Obsidian-style live preview for Markdown.
--
-- * render-markdown.nvim (from the LazyVim `lang.markdown` extra) renders headings,
--   tables, code blocks, lists, checkboxes, callouts, quotes and links.
--   Rendering is shown in normal/command mode; the cursor line and insert mode
--   show the raw Markdown (anti-conceal).
-- * snacks.nvim `image` renders local/remote images and typesets LaTeX math
--   ($...$ and $$...$$) through the Kitty graphics protocol (Ghostty).
--   render-markdown's own unicode LaTeX renderer is disabled so they don't clash.
--
-- Keymaps (global toggles):
--   <leader>um  Render Markdown        (provided by the LazyVim markdown extra)
--   <leader>uP  Markdown images        (images + mermaid charts)
--   <leader>uM  Markdown math (LaTeX)

-- Visibility state for the snacks.image doc renderer.
local show = { image = true, math = true }

-- snacks.image has no public on/off API for document images, so we filter what
-- the document scanner returns. Images that are filtered out get closed on the
-- next inline update, and come back when re-enabled.
local patched = false
local function patch_snacks_image()
  if patched then
    return
  end
  patched = true
  local doc = Snacks.image.doc
  local find_visible = doc.find_visible
  doc.find_visible = function(buf, cb)
    return find_visible(buf, function(imgs)
      cb(vim.tbl_filter(function(img)
        if img.type == "math" then
          return show.math
        end
        return show.image
      end, imgs))
    end)
  end
end

local function refresh_images()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and vim.b[buf].snacks_image_attached then
      pcall(vim.api.nvim_exec_autocmds, "BufWinEnter", {
        group = "snacks.image.inline." .. buf,
        buffer = buf,
      })
    end
  end
end

local function image_toggle(kind, name)
  return Snacks.toggle({
    name = name,
    get = function()
      return show[kind]
    end,
    set = function(state)
      patch_snacks_image()
      show[kind] = state
      refresh_images()
    end,
  })
end

return {
  {
    "MeanderingProgrammer/render-markdown.nvim",
    opts = {
      -- render in normal, command and terminal mode; raw text while inserting
      render_modes = { "n", "c", "t" },
      -- show raw Markdown on the line under the cursor
      anti_conceal = { enabled = true },
      heading = {
        sign = false,
        icons = { "󰲡 ", "󰲣 ", "󰲥 ", "󰲧 ", "󰲩 ", "󰲫 " },
        width = "full",
      },
      -- LazyVim's extra disables this; re-enable it
      checkbox = {
        enabled = true,
        custom = {
          todo = { raw = "[-]", rendered = "󰥔 ", highlight = "RenderMarkdownTodo" },
          cancelled = { raw = "[~]", rendered = "󰰱 ", highlight = "RenderMarkdownError" },
        },
      },
      bullet = { icons = { "●", "○", "◆", "◇" } },
      pipe_table = { preset = "round" },
      quote = { repeat_linebreak = true },
      link = { enabled = true },
      -- LaTeX is typeset by snacks.image instead (avoid double rendering)
      latex = { enabled = false },
    },
  },

  {
    "folke/snacks.nvim",
    ---@type snacks.Config
    opts = {
      image = {
        enabled = true,
        doc = {
          enabled = true,
          inline = true, -- needs unicode placeholders (Ghostty natively, Rex via SNACKS_KITTY)
          float = true,
          max_width = 80,
          max_height = 40,
          -- hide the LaTeX source when rendered; it reappears on the cursor line
          conceal = function(_, type)
            return type == "math"
          end,
        },
        math = {
          enabled = true,
          latex = {
            font_size = "large",
            packages = { "amsmath", "amssymb", "amsfonts", "amscd", "mathtools" },
          },
        },
      },
    },
    init = function()
      -- Rex speaks the Kitty graphics protocol (incl. unicode placeholders) but
      -- identifies itself as `rex` in its XTVERSION reply, which snacks.image does
      -- not recognise. Unknown terminals get `placeholders = nil`, so snacks drops
      -- the inline renderer and falls back to a floating preview that only appears
      -- for the image under the cursor. Tell snacks to treat Rex as kitty.
      if vim.env.TERM_PROGRAM == "rex" and vim.env.SNACKS_KITTY == nil then
        vim.env.SNACKS_KITTY = "1"
      end

      LazyVim.on_very_lazy(function()
        image_toggle("image", "Markdown Images"):map("<leader>uP")
        image_toggle("math", "Markdown Math"):map("<leader>uM")
      end)
    end,
  },

  -- snacks.image needs the `latex` parser to find math in Markdown
  {
    "nvim-treesitter/nvim-treesitter",
    opts = { ensure_installed = { "latex", "markdown", "markdown_inline", "html", "yaml" } },
  },
}
