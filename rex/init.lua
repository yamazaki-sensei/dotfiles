-- Rex のキーバインドを Ghostty（macOS 既定）に揃える
-- Rex の既定と Ghostty の既定で食い違う所と、Rex に既定が無い所だけを書いている。
-- 編集したら `rex config check` → `rex config reload` で反映する。

-- ── タブ ─────────────────────────────────────────────
-- Ghostty: Cmd+9 は「最後のタブ」（Rex 既定は 9 番目のタブ）
rex.bind("cmd+[Digit9]", "client.tab.goto", { index = -1 })

-- ── ウィンドウ ───────────────────────────────────────
-- Ghostty: Cmd+Enter はフルスクリーン切り替え（Rex 既定は自動分割）
rex.bind("cmd+enter", "client.window.fullscreen.toggle")

-- ── 分割（スプリット） ─────────────────────────────────
-- Ghostty: Cmd+Ctrl+矢印 で分割サイズ変更（Rex は既定なし）
rex.bind("cmd+ctrl+left",  "pane.resize", { direction = "left" })
rex.bind("cmd+ctrl+right", "pane.resize", { direction = "right" })
rex.bind("cmd+ctrl+up",    "pane.resize", { direction = "up" })
rex.bind("cmd+ctrl+down",  "pane.resize", { direction = "down" })
-- Ghostty: Cmd+Ctrl+= で分割を均等化（Rex は既定なし）
rex.bind("cmd+ctrl+=", "pane.balance")

-- ── プロンプト移動 ───────────────────────────────────
-- Ghostty: Cmd+Shift+↑/↓ で前後のプロンプトへ（Rex 既定は上下に分割）
-- Rex 既定の Cmd+↑/↓ も同じ動作なので残る
rex.bind("cmd+shift+up",   "client.prompt.previous")
rex.bind("cmd+shift+down", "client.prompt.next")

-- ── 選択・設定 ───────────────────────────────────────
-- Ghostty: Cmd+A で全選択（Rex は既定なし）
rex.bind("cmd+a", "pane.select_all")
-- Ghostty: Cmd+Shift+, で設定の再読み込み（Rex は既定なし）
rex.bind("cmd+shift+,", "client.config.reload")

-- ── 画面クリア ───────────────────────────────────────
-- Ghostty: Cmd+K で画面クリア（Rex 既定はセッション切り替え）
rex.bind("cmd+k", "pane.send_key", { key = "ctrl+l" })
-- セッション切り替えは Cmd+Shift+K に移す
rex.bind("cmd+shift+k", "session.switch")

-- ── Rex 固有の機能とぶつかるもの（必要ならコメントを外す） ──
-- Ghostty: Cmd+N は新規ウィンドウ。Rex では Cmd+N が新規セッション。
-- rex.bind("cmd+n", "client.window.new")
