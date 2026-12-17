# dotfiles

Nix (nix-darwin + home-manager) で macOS の環境構築を宣言的に管理する dotfiles。

## 構成

```
flake.nix    # エントリポイント（nix-darwin + home-manager を統合）
darwin.nix   # macOS システム設定（fish の /etc/shells 登録、homebrew cask など）
home.nix     # ユーザー設定（パッケージ、dotfiles シンボリックリンク、fish / direnv / Karabiner）
bootstrap.sh # 新しい Mac のセットアップ（Nix / Homebrew の導入から chsh まで）
fish/        # fish の設定（config.fish と functions/）
rex/         # Rex のキーバインド（init.lua）
karabiner/   # Karabiner-Elements の設定（karabiner.json と complex_modifications）
flake.lock   # 依存バージョンのロックファイル
```

## セットアップ（新しい Mac）

```bash
git clone https://github.com/yamazaki-sensei/dotfiles.git ~/dotfiles
~/dotfiles/bootstrap.sh
```

clone 先は `~/dotfiles` 固定（`.vim` / fish / `karabiner.json` のリンクがこの場所を直接指すため）。
新しい Mac で最初に `git` を打つと Command Line Tools のインストールダイアログが出るので、
それを済ませてから clone し直す。

`bootstrap.sh` がやること（済んでいる手順は飛ばすので、何度流してもよい）:

1. Nix を入れる（公式 installer。Determinate Systems の installer は 2026 年から
   Determinate Nix しか入れず、nix-darwin に Nix を管理させるこの構成とぶつかる）
2. Homebrew を入れる（nix-darwin は Homebrew 自体は入れず、無いと cask が黙って入らない）
3. nix-darwin の構成をビルドし、`homebrew.casks` を入れる。手で入れたアプリが `/Applications` にあれば
   `brew install --cask --adopt` で Homebrew 管理に引き取る（そのままだと switch 中の `brew bundle` が失敗する）
4. 衝突する `/etc` のファイルを `.before-nix-darwin` に退避して適用する
5. ログインシェルを `/run/current-system/sw/bin/fish` に変える

最後に Karabiner-Elements の権限を 2 つ手で許可する（[Karabiner-Elements](#karabiner-elements) を参照）。

入るバージョンは `flake.lock` で固定した時点のもの（karabiner-elements と Rex は cask なので入れた時点の最新）。
どの Mac でも同じ版になるよう、bootstrap では更新しない。上げたいときは [依存を更新する](#依存を更新する)。

## 設定の反映

Nix の設定ファイル（`home.nix`, `darwin.nix` など）を編集した後:

```bash
sudo darwin-rebuild switch --flake ~/dotfiles#ST-M-D3JHGXX37T
```

`sudo` は必須（nix-darwin は root でないと `system activation must now be run as root` で止まる）。

`#ST-M-D3JHGXX37T` は省略しない。省略すると `darwin-rebuild` は
`scutil --get LocalHostName` の値（この Mac では `MacBook-Pro`）を構成名に使い、
`does not provide attribute 'darwinConfigurations.MacBook-Pro'` で失敗する。
LocalHostName は macOS 側の都合で変わりうるので、構成名は `flake.nix` の
`hostname`（= `hostname` コマンドの値）に固定して明示する。

## よく使う操作

### パッケージを追加する

`home.nix` の `home.packages` にパッケージを追加して `sudo darwin-rebuild switch` する。

```nix
# home.nix
home.packages = with pkgs; [
  fish
  git
  gh
  # ↓ 追加
  jq
  ripgrep
];
```

パッケージの検索:

```bash
nix search nixpkgs <パッケージ名>
```

### dotfile を追加する

`home.nix` の `home.file` にエントリを追加する。

```nix
home.file = {
  # 既存のエントリ...
  ".新しいファイル".source = ./新しいファイル;
};
```

`source = ./path` は nix store への read-only symlink になる。そのファイルを
**アプリや自分自身が書き換える**場合（vim が `~/.vim/.netrwhist` を書くなど）は
store に置けないので、working copy を指す out-of-store symlink にする。

```nix
".vim".source =
  config.lib.file.mkOutOfStoreSymlink
    "${config.home.homeDirectory}/dotfiles/.vim";
```

### fish

本体は nixpkgs 版（`/run/current-system/sw/bin/fish`）。`darwin.nix` の
`environment.shells` で `/etc/shells` に載せ、`bootstrap.sh` が `chsh` する。
`programs.fish.enable` だけでは `/etc/shells` に載らない点に注意。

設定は `fish/config.fish` と `fish/functions/` だけを、repo への out-of-store symlink で載せている。
インストーラの追記や `funcsave` / `fish_config prompt save` はそのまま repo に書き込まれ、`git diff` に出る。

| パス | 管理 | 理由 |
|---|---|---|
| `~/.config/fish/config.fish` | repo へのリンク | alias、`repo`（`Ctrl-G` で ghq + fzf）などの関数、PATH |
| `~/.config/fish/functions/` | repo へのリンク | プロンプトと `open-worktree-branch` |
| `~/.config/fish/fish_variables` | 管理外 | `set -U` の保存先。fish が実行時に書き換えるマシンごとの状態。色も既定値なので共有不要 |
| `~/.config/fish/completions/` | 管理外 | 各ツールが生成する |

### vim

本体は nixpkgs 版（`home.packages`）で、macOS 付属の `/usr/bin/vim` より PATH の前に来る。
設定は `.vimrc` と `~/.vim`（repo への out-of-store symlink）。プラグインは使っていない。

### direnv

`programs.direnv` で入れる。`nix-direnv.enable = true` は必須で、外してはいけない
（direnv 組み込みの `use_flake` はキャッシュを持たず、`cd` のたびに flake を再評価する）。
シェル統合は `fish/config.fish` の `direnv hook fish` が担当している。

### Karabiner-Elements

アプリ本体は `darwin.nix` の `homebrew.casks` で入れる。DriverKit のシステム機能拡張を含むため、nixpkgs 版（`services.karabiner-elements`）ではなく公式 pkg を使っている。

設定ファイルの扱いは 2 種類:

| パス | 方式 | 理由 |
|---|---|---|
| `~/.config/karabiner/karabiner.json` | repo への out-of-store symlink | GUI がこのファイルを書き換えるため、read-only な nix store は指せない。GUI で設定を変えるとそのまま `git diff` に出る |
| `~/.config/karabiner/assets/complex_modifications/` | store への symlink（`recursive = true`） | インポート済みルールは読み取り専用。ディレクトリ自体は実体なので GUI からの新規インポートも可能 |

つまり **GUI で設定を変えたらそのまま commit すればよい**。逆に repo 側の `karabiner/karabiner.json` を直接編集した場合は、Karabiner が変更を検知して即座に反映する。

新しいマシンでは `bootstrap.sh` の後、システム設定で以下の許可が必要:

- 「プライバシーとセキュリティ」→ 入力監視 → Karabiner-Elements
- 「一般」→ ログイン項目と機能拡張 → ドライバ機能拡張 → Karabiner-VirtualHIDDevice

もし Karabiner が symlink を実ファイルで置き換えてしまう挙動を見せたら（`ls -l ~/.config/karabiner/karabiner.json` で確認）、`home.nix` の `mkOutOfStoreSymlink` をやめて `home.activation` でのコピー方式に切り替える。

### Rex

アプリ本体と `rex` CLI は `darwin.nix` の `homebrew.casks`（`rex-app`）で入れる。
cask は `auto_updates` なので、以後の更新は Rex 自身の自動アップデートに任せる。

| 設定 | 場所 | 方式 |
|---|---|---|
| キーバインド | `~/.config/rex/init.lua` | repo の `rex/init.lua` への out-of-store symlink。編集したら `rex config check` → `rex config reload` |
| 外観・テーマなどの GUI 設定 | `com.superlogical.rex` の defaults | `darwin.nix` の `system.defaults.CustomUserPreferences` |

GUI 設定は switch のたびに `darwin.nix` の値で書き戻される。GUI で変えたら
`defaults read com.superlogical.rex` で値を確かめて `darwin.nix` も直す。
ウィンドウ位置や接続中のサーバーなど、マシン固有の状態は載せていない。

Claude Code から Rex を操作する skill（`~/.claude/skills/rex/`）は dotfiles の管理外。
必要なら新しい Mac で `rex skill setup` を流す。

### 依存を更新する

```bash
# すべての入力を最新に更新
nix flake update --flake ~/dotfiles

# 特定の入力だけ更新
nix flake update nixpkgs --flake ~/dotfiles

# 更新後に反映
sudo darwin-rebuild switch --flake ~/dotfiles#ST-M-D3JHGXX37T
```

## コマンド

### open-worktree-branch — worktree が掴んでいるブランチをメインで開く

git は同じブランチを複数の worktree で同時に checkout できないので、Claude Code などが
`.claude/worktrees/` に作った worktree のブランチをメインの作業ディレクトリで開こうとすると
`fatal: '<branch>' is already used by worktree at ...` で失敗する。
worktree 側を detached HEAD にしてブランチを解放してから、メインで checkout し直す。

実体は `open_worktree_branch.sh`。3 通りの呼び方がある:

```bash
git owb <branch>                 # git alias（どのシェルからでも使える）
open-worktree-branch <branch>    # fish 関数
bash ~/dotfiles/open_worktree_branch.sh <branch>
```

fish は home-manager 管理外で、PATH も環境によって当てにならないので、
シェル非依存な git alias を正とする。fish 関数は打ち慣れた名前のために残してある。

| オプション | 挙動 |
|---|---|
| （なし） | worktree を detach するだけ。ディレクトリと未コミット変更はそのまま残る |
| `--move-changes` | worktree の未コミット変更（未追跡含む）を stash 経由でメイン側へ移す |
| `--remove` | ブランチ解放後に worktree 自体を削除する |

引数なしで実行すると、worktree が掴んでいるブランチの一覧が出る。

```bash
git owb
```

未コミット変更がある worktree は、`--move-changes` を付けない限り中断する。
stash スタックは worktree 間で共有されるため、一意なタグを付けて SHA で apply / drop している
（他セッションのエントリを誤って pop しないよう、bare な `git stash pop` は使わない）。
メインでの checkout に失敗した場合は worktree のブランチと stash を復元してから終了する。

`--remove` は、実行しているシェルの足元の worktree を消そうとした場合は中断する。

## ファイルの役割

| ファイル | 役割 |
|---|---|
| `flake.nix` | nixpkgs, nix-darwin, home-manager の入力定義とシステム構成 |
| `darwin.nix` | macOS システムレベルの設定（fish シェル有効化、Nix 設定、homebrew cask） |
| `home.nix` | ユーザーレベルの設定（パッケージ、dotfiles リンク、fish / direnv / Karabiner 設定） |
| `bootstrap.sh` | 新しい Mac のセットアップ（Nix / Homebrew の導入、nix-darwin の適用、chsh） |
| `fish/` | fish の設定実体（`~/.config/fish` からリンクされる） |
| `rex/` | Rex のキーバインド（`~/.config/rex/init.lua` からリンクされる） |
| `karabiner/` | Karabiner-Elements の設定実体（`~/.config/karabiner` からリンクされる） |
| `open_worktree_branch.sh` | worktree が掴んでいるブランチをメインで開く（`git owb` / `open-worktree-branch`） |
| `flake.lock` | 入力のバージョン固定（自動生成、コミットに含める） |

## 旧スクリプトとの対応

| 旧 | 新 (Nix) |
|---|---|
| `install.sh`（シンボリックリンク作成） | `home.file` in `home.nix` |
| `initial_tasks.sh`（brew install） | `home.packages` in `home.nix` |
| `initial_tasks.sh`（chsh / /etc/shells） | `environment.shells` in `darwin.nix` + `bootstrap.sh` |
| `initial_tasks.sh`（brew cask） | `homebrew.casks` in `darwin.nix` |

## トラブルシューティング

### `darwin-rebuild` が見つからない

まだ一度も適用していない。`~/dotfiles/bootstrap.sh` を流す。

### `Unexpected files in /etc, aborting activation`

macOS のアップデートで `/etc/zshrc` などが戻されたときに出る。`~/dotfiles/bootstrap.sh` を流し直せば、
該当ファイルを `.before-nix-darwin` に退避してから適用する。

### flake.nix の変更が反映されない

新規ファイルは `git add` しないと Nix から見えない:

```bash
git add -N 新しいファイル
sudo darwin-rebuild switch --flake ~/dotfiles#ST-M-D3JHGXX37T
```

### 前の世代に戻したい

```bash
# 世代一覧を確認
darwin-rebuild --list-generations

# 一つ前に戻す
sudo darwin-rebuild switch --rollback
```
