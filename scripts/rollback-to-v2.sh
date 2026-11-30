#!/bin/bash
# 正規 URL（main）を v2.0.5 の中身に戻す（v3 を取り下げるとき用。2026-11-30 に v3.1.1 へ差し替えた際に用意）。
# 履歴は消さず、「差し替え直前の main（タグ v2.0.5-final）と同じ中身に戻す」コミットを 1 つ足すだけ。push はしない（確認してから手で push する）。
# .github/（配置のワークフロー）だけは今のものを残す：v2.0.5 当時のワークフローには deploy-pages の不具合の回避（アップロード後に待つ）が無く、戻したあとの配置が失敗するため。
# 使い方：ブランチ main で  bash scripts/rollback-to-v2.sh  →  内容を確認  →  git push origin main  →  Actions の完了後に正規 URL を確認
set -e
cd "$(dirname "$0")/.."
if [ "$(git rev-parse --abbrev-ref HEAD)" != "main" ]; then echo "ブランチ main で実行してください"; exit 1; fi
if [ -n "$(git status --porcelain)" ]; then echo "未コミットの変更があります。片付けてから実行してください"; exit 1; fi
if ! git rev-parse -q --verify "refs/tags/v2.0.5-final^{commit}" >/dev/null; then echo "タグ v2.0.5-final がありません。git fetch --tags を実行してください"; exit 1; fi
git restore --source=v2.0.5-final --staged --worktree -- . ':!.github'
if [ -z "$(git status --porcelain)" ]; then echo "すでに v2.0.5 の中身です。何もしません"; exit 0; fi
git commit -q -m "v2.0.5 に戻す（v3 を取り下げ。サイトの中身はタグ v2.0.5-final と同じ。配置のワークフローは今のまま）"
if ! git diff --quiet v2.0.5-final HEAD -- . ':!.github'; then echo "中身が v2.0.5-final と一致しません。push しないでください"; exit 1; fi
echo "v2.0.5 の中身に戻すコミットを作りました（.github/ 以外は v2.0.5-final と一致）。確認して: git push origin main"
