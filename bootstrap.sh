#!/bin/bash
# 新しい Mac をこの dotfiles の状態にする。
#
#   git clone https://github.com/yamazaki-sensei/dotfiles.git ~/dotfiles
#   ~/dotfiles/bootstrap.sh
#
# 済んでいる手順は飛ばすので、何度流しても同じ結果になる。途中で止まったら、
# 原因を直してもう一度流せばよい。
# sudo / chsh のパスワードと、Nix のインストーラの確認を途中で求められる。
set -euo pipefail

DOTFILES="$HOME/dotfiles"
# flake.nix の username / hostname と揃える
FLAKE_USER="hiraku.578"
FLAKE_HOST="ST-M-D3JHGXX37T"
FISH=/run/current-system/sw/bin/fish
NIX=(nix --extra-experimental-features "nix-command flakes")

step() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }
skip() { printf '    済み: %s\n' "$*"; }
die() { printf '\033[1;31merror: %s\033[0m\n' "$*" >&2; exit 1; }

[[ $(uname -s) == Darwin && $(uname -m) == arm64 ]] ||
  die "Apple Silicon の macOS 専用 (flake.nix は aarch64-darwin 固定)"
[[ $(id -un) == "$FLAKE_USER" ]] ||
  die "flake.nix の username ($FLAKE_USER) と実行ユーザー ($(id -un)) が違う"
# home.nix の out-of-store symlink (.vim / fish / karabiner.json) は ~/dotfiles を直接指す
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)
[[ -d $DOTFILES && $here == "$(cd "$DOTFILES" && pwd -P)" ]] ||
  die "$DOTFILES に clone して、そこの bootstrap.sh を実行する (今: $here)"

# Homebrew のインストーラ (NONINTERACTIVE) は sudo を聞けないので、先に通しておく
sudo -v
while true; do sudo -n true; sleep 50; kill -0 "$$" || exit; done 2>/dev/null &

step "Nix"
if [[ -x /nix/var/nix/profiles/default/bin/nix ]]; then
  skip "$(/nix/var/nix/profiles/default/bin/nix --version)"
else
  # Determinate Systems の installer は 2026 年から Determinate Nix しか入れず、
  # darwin.nix の前提 (nix-darwin が Nix を管理する = nix.enable = true) とぶつかる。
  # 公式の installer で upstream の Nix を入れる。
  sh <(curl --proto '=https' --tlsv1.2 -sSfL https://nixos.org/nix/install) --daemon
fi
set +u # nix-daemon.sh は未定義変数を参照する
# shellcheck source=/dev/null
. /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
set -u

step "Homebrew (karabiner-elements の cask 用)"
# nix-darwin の homebrew モジュールは Homebrew 自体を入れない。無いと
# "Homebrew is not installed, skipping..." と出るだけで switch が成功してしまう。
if [[ -x /opt/homebrew/bin/brew ]]; then
  skip "$(/opt/homebrew/bin/brew --version | head -1)"
else
  NONINTERACTIVE=1 /bin/bash -c \
    "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

step "nix-darwin の構成をビルド"
system=$("${NIX[@]}" build --no-link --print-out-paths \
  "$DOTFILES#darwinConfigurations.$FLAKE_HOST.system")
echo "    $system"

step "Homebrew cask を入れる (手で入れたアプリは Homebrew 管理に引き取る)"
# switch 中の `brew bundle` は、同じアプリが /Applications に手で置かれていると
# "already an App" で失敗し、activation ごと止まる。--adopt なら置いてあるアプリを
# そのまま引き取る (auto_updates の cask はバージョン差も問わない)。無ければ普通に入る。
while IFS= read -r cask; do
  if /opt/homebrew/bin/brew list --cask "$cask" >/dev/null 2>&1; then
    skip "$cask"
  else
    /opt/homebrew/bin/brew install --cask --adopt "$cask"
  fi
done < <("${NIX[@]}" eval --raw "$DOTFILES#darwinConfigurations.$FLAKE_HOST.config.homebrew.casks" \
  --apply 'cs: builtins.concatStringsSep "\n" (map (c: c.name) cs) + "\n"')

step "nix-darwin が管理する /etc のファイルを退避"
# Nix のインストーラが書き換えた /etc/zshrc や、手で足した /etc/shells などがあると
# nix-darwin は "Unexpected files in /etc" で止まり、.before-nix-darwin を付けて
# 退避するよう求めてくる。その退避をここで済ませる。
# macOS のアップデートで /etc/zshrc などが戻されたときも、流し直せば同じく退避される。
moved=0
while IFS= read -r -d '' link; do
  sub=${link#"$system/etc/"}
  f=/etc/$sub
  [[ -f $f && ! -L $f ]] || continue # 未作成・nix-darwin のリンク済み・通常ファイル以外は触らない
  dst=$f.before-nix-darwin
  [[ -e $dst ]] && dst=$dst.$(date +%Y%m%d%H%M%S)
  sudo mv "$f" "$dst"
  echo "    $f -> $dst"
  moved=1
done < <(find -H "$system/etc" -type l -print0)
((moved)) || skip "衝突なし"

step "nix-darwin を適用"
sudo "$system/sw/bin/darwin-rebuild" switch --flake "$DOTFILES#$FLAKE_HOST"

step "ログインシェルを nix の fish にする"
current=$(dscl . -read "/Users/$FLAKE_USER" UserShell | awk '{print $2}')
if [[ $current == "$FISH" ]]; then
  skip "$FISH"
else
  chsh -s "$FISH"
fi

step "完了"
cat <<'EOF'
    新しいターミナルを開くと fish で起動する。
    Karabiner-Elements は初回だけ、システム設定で次の 2 つを許可する:
      - プライバシーとセキュリティ → 入力監視 → Karabiner-Elements
      - 一般 → ログイン項目と機能拡張 → ドライバ機能拡張 → Karabiner-VirtualHIDDevice
EOF
