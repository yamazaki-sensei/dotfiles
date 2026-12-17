{ config, pkgs, ... }:

{
  home.stateVersion = "24.11";

  # Packages (replaces `brew install` in initial_tasks.sh)
  home.packages = with pkgs; [
    fish
    git
    gh
    rbenv
    tig
    vim # macOS 付属の /usr/bin/vim ではなく nixpkgs 版を使う
    fzf
    ghq
    nodejs_24
    mise
  ];

  # Dotfiles symlinks (replaces install.sh)
  home.file = {
    ".gitconfig".source = ./.gitconfig;
    ".gitignore".source = ./.gitignore;
    ".gvimrc".source = ./.gvimrc;
    ".ideavimrc".source = ./.ideavimrc;
    ".inputrc".source = ./.inputrc;
    # vim は ~/.vim 配下に .netrwhist を書き込むので、read-only な nix store には
    # 置けない。karabiner.json と同じく working copy を指す。
    ".vim".source =
      config.lib.file.mkOutOfStoreSymlink
        "${config.home.homeDirectory}/dotfiles/.vim";
    ".vimrc".source = ./.vimrc;
    ".xvimrc".source = ./.xvimrc;
    ".tigrc".source = ./.tigrc;
    "create_git_pr.sh".source = ./create_git_pr.sh;
    ".git_template".source = ./.git_template;
  };

  # direnv は必ず nix-direnv と併用する。
  # direnv 本体の組み込み use_flake はキャッシュを持たず、cd のたびに
  # nix print-dev-env を実行する (teachme_web_duvel の flake で実測 4.5s +
  # 7,000 ファイルの store へのコピー + `removing profile version N`)。
  # nix-direnv は評価結果を .direnv/*.rc に保存し、flake.nix / flake.lock が
  # 変わったときだけ再評価するので、2 回目以降は数十 ms で済む。
  #
  # シェル統合は fish/config.fish の `direnv hook fish` が担っている
  # (programs.fish は使っていないので HM 側の integration は書き出されない)。
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  # Fish: config.fish と functions/ だけを載せる。
  # どちらも working copy への out-of-store symlink にしている。OrbStack などの
  # インストーラが config.fish に追記し、`funcsave` / `fish_config prompt save` は
  # functions/ に書き込むので、read-only な store は指せない (書き込みはそのまま
  # `git diff` に出る)。
  # fish_variables (`set -U` の保存先) と completions/ (ツールが生成する) は fish が
  # 実行時に書き換えるマシンごとの状態なので載せない。色も既定値のままなので
  # fish_variables を共有する必要はない。
  xdg.configFile."fish/config.fish".source =
    config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/dotfiles/fish/config.fish";
  xdg.configFile."fish/functions".source =
    config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/dotfiles/fish/functions";

  # Rex: キーバインド (Ghostty に揃えたもの)。編集したら `rex config check` →
  # `rex config reload` で反映するので、その場で書ける working copy を指す。
  # ファイル単位でリンクする: ~/.config/rex/ には Claude Code が置いた
  # .claude/settings.local.json など、repo に入れたくないものもできる。
  xdg.configFile."rex/init.lua".source =
    config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/dotfiles/rex/init.lua";

  # Karabiner-Elements
  # karabiner.json is rewritten by the Karabiner GUI itself, so it can't point
  # at the read-only nix store. Symlink to the working copy in this repo
  # instead: GUI edits land straight in `git diff`.
  xdg.configFile."karabiner/karabiner.json".source =
    config.lib.file.mkOutOfStoreSymlink
      "${config.home.homeDirectory}/dotfiles/karabiner/karabiner.json";
  # Imported rule presets are read-only inputs. `recursive` keeps the directory
  # itself writable so new imports from the GUI still work.
  xdg.configFile."karabiner/assets/complex_modifications" = {
    source = ./karabiner/assets/complex_modifications;
    recursive = true;
  };

  # Let home-manager manage itself
  programs.home-manager.enable = true;
}
