{
  inputs,
  ...
}:
{
  flake-file.inputs.nixvim.url = "github:nix-community/nixvim";

  # Neovim built and configured through Nix. Plugins are installed declaratively;
  # there is no separate lazy.nvim or manual installation.
  den.aspects.nixvim.nixos =
    { ... }:
    {
      imports = [ inputs.nixvim.nixosModules.nixvim ];
      programs.nixvim = {
        enable = true;
        defaultEditor = true;
        viAlias = true;
        vimAlias = true;

        colorschemes.catppuccin.enable = true;

        globals.mapleader = " ";

        opts = {
          number = true;
          relativenumber = true;
          shiftwidth = 2;
          tabstop = 2;
          expandtab = true;
          termguicolors = true;
          clipboard = "unnamedplus";
          signcolumn = "yes";
          updatetime = 250;
          splitright = true;
          scrolloff = 8;
        };

        keymaps = [
          {
            mode = "n";
            key = "<leader>w";
            action = "<cmd>write<cr>";
            options.desc = "Save file";
          }
          {
            mode = "n";
            key = "<leader>q";
            action = "<cmd>quit<cr>";
            options.desc = "Close window";
          }
          {
            mode = "n";
            key = "<leader>e";
            action = "<cmd>Neotree toggle<cr>";
            options.desc = "File tree";
          }
          {
            mode = "n";
            key = "<leader>ff";
            action = "<cmd>Telescope find_files<cr>";
            options.desc = "Find file";
          }
          {
            mode = "n";
            key = "<leader>fg";
            action = "<cmd>Telescope live_grep<cr>";
            options.desc = "Search text";
          }
          {
            mode = "n";
            key = "<leader>fb";
            action = "<cmd>Telescope buffers<cr>";
            options.desc = "Open buffers";
          }
          {
            mode = "n";
            key = "<leader>gd";
            action = "<cmd>lua vim.lsp.buf.definition()<cr>";
            options.desc = "Go to definition";
          }
          {
            mode = "n";
            key = "<leader>gr";
            action = "<cmd>lua vim.lsp.buf.references()<cr>";
            options.desc = "Symbol references";
          }
          {
            mode = "n";
            key = "<leader>rn";
            action = "<cmd>lua vim.lsp.buf.rename()<cr>";
            options.desc = "Rename symbol";
          }
          {
            mode = "n";
            key = "<leader>ca";
            action = "<cmd>lua vim.lsp.buf.code_action()<cr>";
            options.desc = "LSP actions";
          }
          {
            mode = "n";
            key = "<leader>d";
            action = "<cmd>lua vim.diagnostic.open_float()<cr>";
            options.desc = "Show diagnostics";
          }
          {
            mode = "n";
            key = "<leader>t";
            action = "<cmd>ToggleTerm<cr>";
            options.desc = "Terminal";
          }
        ];

        plugins = {
          lualine.enable = true;
          which-key.enable = true;
          web-devicons.enable = true;
          comment.enable = true;
          vim-surround.enable = true;
          nvim-autopairs.enable = true;
          toggleterm.enable = true;

          gitsigns.enable = true;

          telescope = {
            enable = true;
            settings.defaults = {
              file_ignore_patterns = [
                "^.git/"
                "^node_modules/"
              ];
            };
          };

          treesitter = {
            enable = true;
            settings.highlight.enable = true;
          };

          neo-tree = {
            enable = true;
            settings = {
              close_if_last_window = true;
              window.width = 32;
            };
          };

          cmp = {
            enable = true;
            settings = {
              mapping = {
                "<C-Space>" = "cmp.mapping.complete()";
                "<C-e>" = "cmp.mapping.abort()";
                "<CR>" = "cmp.mapping.confirm({ select = true })";
                "<C-n>" = "cmp.mapping.select_next_item()";
                "<C-p>" = "cmp.mapping.select_prev_item()";
              };
              sources = [
                { name = "nvim_lsp"; }
                { name = "buffer"; }
                { name = "path"; }
              ];
            };
          };
          cmp-nvim-lsp.enable = true;
          cmp-buffer.enable = true;
          cmp-path.enable = true;

          lsp = {
            enable = true;
            servers = {
              nixd.enable = true;
              lua_ls.enable = true;
              pyright.enable = true;
            };
          };
        };
      };
    };
}
