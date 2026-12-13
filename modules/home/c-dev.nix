# C programming on every PC, mainly with Neovim: gcc, make, gdb, pkg-config and bear (compile_commands.json for
# the language server), clangd through nixvim, and :Termdebug (built into Neovim) on top of gdb.
# clangd comes from clang-tools, about 2 GiB of closure: a host short on disk turns it off with
# my.c.clangd = false (no host does today; the hp has it on by choice of DavideMark, 2026-12-13, but its 1.8 GB of
# RAM is tight for clangd). Treesitter already has the C grammar.
{ config, lib, pkgs, ... }:

{
  options.my.c.clangd = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "Install clangd (clang-tools, ~2 GiB) and enable it as the C/C++ language server in Neovim.";
  };

  config = {
    home.packages = with pkgs; [
      gcc
      gnumake
      gdb
      pkg-config
      bear
    ];

    programs.nixvim = {
      plugins.lsp.servers.clangd.enable = config.my.c.clangd;
      keymaps = [
        { mode = "n"; key = "<leader>dg"; action = "<cmd>packadd termdebug | Termdebug<CR>"; options.desc = "Debug with gdb (Termdebug)"; }
      ];
    };
  };
}
