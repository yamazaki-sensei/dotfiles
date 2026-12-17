{ pkgs, ... }:

{
  # Nix settings
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # Let a flake opt into binary caches through its own `nixConfig`
  # (teachme_web's flake pulls ruby from nixpkgs-ruby.cachix.org).
  # Listing the cache in `trusted-substituters` is not enough: the matching
  # `trusted-public-keys` is a restricted setting, so the daemon keeps warning
  # "ignoring the client-specified setting" for every untrusted user - on every
  # `nix develop` / direnv load. Trusting the user silences both warnings and
  # makes the cache actually apply. Which flake settings are accepted is
  # recorded per value in ~/.local/share/nix/trusted-settings.json.
  # A trusted user can effectively act as root through the daemon; acceptable
  # on a single-user dev machine.
  nix.settings.trusted-users = [ "root" "@admin" ];

  # Do not print `warning: Git tree '...' is dirty` on every flake command.
  # Entering a devShell from a dirty worktree is the normal case here.
  nix.settings.warn-dirty = false;

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # Load the nix environment (PATH etc.) from /etc/fish for the nix-built fish.
  programs.fish.enable = true;
  # programs.fish.enable alone does NOT touch /etc/shells. Without this entry
  # `chsh -s /run/current-system/sw/bin/fish` is refused (bootstrap.sh does it).
  environment.shells = [ pkgs.fish ];

  # System-level packages (if needed)
  environment.systemPackages = [];

  # Homebrew casks that can't (reasonably) be installed from nixpkgs.
  # Karabiner-Elements ships a DriverKit system extension, so the official
  # pkg installer is used rather than `services.karabiner-elements`
  # (nixpkgs lags behind and re-grants of Input Monitoring would be needed).
  homebrew = {
    enable = true;
    casks = [
      "karabiner-elements"
      # Rex (superlogical) の terminal multiplexer。cask が `rex` CLI と補完も
      # /opt/homebrew に入れる。nixpkgs には無い。
      "rex-app"
    ];
    # Leave manually installed brew packages alone
    onActivation.cleanup = "none";
  };

  # Rex の GUI 設定のうち、マシン間で揃えたいものだけ。ウィンドウ位置、接続中の
  # サーバー、最後に開いたセッションなどのマシン固有の状態は載せない。
  # switch のたびに書き戻すので、GUI で変えたらここも直す
  # (`defaults read com.superlogical.rex` で今の値を見られる)。
  # キーバインドは ~/.config/rex/init.lua (home.nix)。
  system.defaults.CustomUserPreferences."com.superlogical.rex" = {
    "Workspace.appearance" = "dark";
    "Workspace.darkThemeID" = "merino-dark";
    "Workspace.lightThemeID" = "merino-light";
    "Workspace.interfaceStyle" = "blendTheme";
    "Workspace.tabIconTintMode" = "off";
    "Workspace.activityGrouping" = "priority";
    "rex.agents.names-sessions" = false;
    # cask は auto_updates なので、最新への追従は Rex 自身の Sparkle に任せる
    SUEnableAutomaticChecks = true;
    SUAutomaticallyUpdate = true;
  };

  # Used for backwards compatibility
  system.stateVersion = 6;
}
