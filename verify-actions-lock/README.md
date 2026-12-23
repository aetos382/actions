# verify-actions-lock

ワークフローの `uses` と、[gh-actions-lock](https://github.com/github/gh-actions-lock) のロックファイル（`.github/workflows/actions.lock`）が対応していることを確かめる action です。

## 使い方

```yaml
jobs:
  actions-lock:
    runs-on: ubuntu-latest
    permissions:
      contents: read
    steps:
      - uses: actions/checkout@v7
        with:
          persist-credentials: false
      - uses: aetos382/actions/verify-actions-lock@v1
```

- checkout は、呼ぶ側で先に行います。
- GitHub ホステッドの Ubuntu ランナーで動かします。`gh` と `jq` を使います。
- `renovate.json` の `constraints.ghActionsLock` に、gh-actions-lock のバージョンを書いておきます。Renovate がロックファイルを作り直すときと同じバージョンで検証するためです。

  ```json
  {
    "constraints": {
      "ghActionsLock": "v0.5.1"
    }
  }
  ```

## 確かめること

すべてのワークフローを調べ、次のどれかに当てはまると失敗します。ワークフローとロックファイルは書き換えません。

- `renovate.json` から `constraints.ghActionsLock` を読めない。
- ワークフローの `uses` とロックファイルが対応していない。
- ロックファイルのコミットが、action のリポジトリの履歴に無い。
- ロックファイルを読めない。
- `gh actions-lock --verify` が、ほかの error か warning を出す。GitHub の API に届かず、コミットを確かめられなかったときも含みます。

ロックファイルが古いときは、手元で `gh actions-lock` を実行し、結果をコミットします。
