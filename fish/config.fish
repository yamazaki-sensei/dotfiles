# alias
alias rm='rm -i'
alias be='bundle exec'
alias g='git'
alias clearcache='rm -fr ~/Library/Developer/Xcode/DerivedData/*; rm -fr ~/Library/Caches/org.carthage.CarthageKit/; rm -fr ~/Library/Caches/carthage/'
alias killapps='launchctl reboot aps'
alias dcm='docker compose'
set -g fish_mode_prompt top
set -g fish_user_paths "/usr/local/opt/libxml2/bin" $fish_user_paths

function into
  if docker compose exec $argv[1] which bash > /dev/null 2>&1
    docker compose exec $argv[1] bash
  else
    docker compose exec $argv[1] sh
  end
end

# PATH
set PATH /run/current-system/sw/bin $PATH
set PATH $HOME/.nodebrew/current/bin $PATH
set PATH $HOME/Library/Android/sdk/platform-tools $PATH
set PATH $HOME/go/bin $PATH
set PATH /Applications/"Android Studio.app"/Contents/jre/jdk/Contents/Home/bin $PATH
# Aqua
if set -q AQUA_ROOT_DIR
    set -gx PATH $AQUA_ROOT_DIR/bin $PATH
else if set -q XDG_DATA_HOME
    set -gx PATH $XDG_DATA_HOME/aquaproj-aqua/bin $PATH
else
    set -gx PATH $HOME/.local/share/aquaproj-aqua/bin $PATH
end
set -gx AQUA_GLOBAL_CONFIG $HOME/.config/aquaproj-aqua/aqua.yaml
set JAVA_HOME /Applications/"Android Studio.app"/Contents/jre/jdk/Contents/Home

set -U fish_prompt_pwd_dir_length 0

set -gx PKG_CONFIG_PATH "/usr/local/opt/libxml2/lib/pkgconfig"

# eMudhra (emSign) 中間CA鍵漏洩の暫定対策 (2026-10-22)
# /etc/ssl/cert.pem と aws-cli / gcloud 同梱のバンドルに emSign ECC Root CA - G3 と AAA が残っているので、
# 更新済みの Homebrew ca-certificates (2026-10-20 以降) に向ける。OS と各ツールが修正されたら外す
set -l ca_bundle /opt/homebrew/etc/ca-certificates/cert.pem
if test -r $ca_bundle
    set -gx SSL_CERT_FILE $ca_bundle
    set -gx CURL_CA_BUNDLE $ca_bundle
    set -gx GIT_SSL_CAINFO $ca_bundle
    set -gx AWS_CA_BUNDLE $ca_bundle
    set -gx CLOUDSDK_CORE_CUSTOM_CA_CERTS_FILE $ca_bundle
end

function repo
  set -l selected
  if set -q argv[1]
    set selected (ghq list | fzf --query $argv[1])
  else
    set selected (ghq list | fzf --query (commandline -b))
  end
  if test -n "$selected"
    cd (ghq root)/$selected
  end
  commandline -f repaint
end

function fzf_select_history
  history | fzf --query (commandline) | read -l selected
  and commandline -r -- $selected
  commandline -f repaint
end

function fish_user_key_bindings
  bind \cr fzf_select_history
  bind \cg repo
end

set -g fish_user_paths "/usr/local/opt/qt/bin" $fish_user_paths

if status is-interactive; and test -x /opt/homebrew/bin/brew
    eval (/opt/homebrew/bin/brew shellenv)
    # nix の fish は Homebrew の補完 (rex-app cask の rex など) を読まないので足す
    set -l brew_completions /opt/homebrew/share/fish/vendor_completions.d
    contains -- $brew_completions $fish_complete_path
    or set -a fish_complete_path $brew_completions
end

status --is-interactive; and rbenv init - fish | source

# Added by OrbStack: command-line tools and integration
# This won't be added again if you remove it.
source ~/.orbstack/shell/init2.fish 2>/dev/null || :


# nix devShell の評価は direnv の既定 5s に収まらないため、
# 「is taking a while to execute」の警告閾値を上げる。
set -gx DIRENV_WARN_TIMEOUT 20s

direnv hook fish 2>/dev/null | source
mise activate fish | source

# The next line updates PATH for the Google Cloud SDK.
if [ -f '/Users/hiraku.578/Downloads/temp/google-cloud-sdk/path.fish.inc' ]; . '/Users/hiraku.578/Downloads/temp/google-cloud-sdk/path.fish.inc'; end
