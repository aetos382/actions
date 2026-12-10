# CLAUDE.md

aetos382 のリポジトリで共通して使う GitHub Actions の action を提供するリポジトリ。action は、リポジトリ直下のディレクトリごとに 1 つ置き（`<name>/action.yml`）、呼ぶ側は `aetos382/actions/<name>@v1` のようにタグで参照する。

## ソース管理

`main` ブランチにはコミットしない。トピック ブランチを作ってからコミットする。

## 検証

- シェル スクリプトを変更したら、`git ls-files '*.sh'` のファイルに `shellcheck` を実行する。
- ワークフローの `uses` を足す・変える・消したら、`gh actions-lock` を実行して `.github/workflows/actions.lock` を作り直す。
