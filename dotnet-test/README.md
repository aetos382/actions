# dotnet-test

.NET のソリューションを Release でビルドしてテストし、結果を GitHub Actions に表示する action です。

## 使い方

```yaml
jobs:
  test:
    runs-on: ubuntu-latest
    permissions:
      contents: read
    steps:
      - uses: actions/checkout@v7
      - uses: actions/setup-dotnet@v6
        with:
          global-json-file: global.json
      - uses: aetos382/actions/dotnet-test@v1
        with:
          build-args: |
            -p:Version=0.0.0
```

- checkout と .NET SDK の用意は、呼ぶ側で先に行います。リポジトリ固有の準備や、できたパッケージの保存も、呼ぶ側のステップで行います。
- リポジトリの直下で `dotnet build` と `dotnet test` を実行します。直下にソリューションを 1 つだけ置きます。

## 前提

- .NET SDK 11 以降を使います。
- global.json の `test.runner` を `Microsoft.Testing.Platform` にします。
- すべてのテスト プロジェクトが、`Microsoft.Testing.Extensions.GitHubActionsReport` と `Microsoft.Testing.Extensions.CodeCoverage` を参照します。[Aetos.Build.Sdk](https://github.com/aetos382/msbuild-sdks) 0.1.3 以降と MSTest.Sdk を使うプロジェクトでは、どちらも自動で参照されます。

## 入力

| 名前 | 必須 | 説明 |
| --- | --- | --- |
| `build-args` | いいえ | `dotnet build` に足す引数です。1 行に 1 つ書きます。 |
| `test-args` | いいえ | `dotnet test` に足す引数です。1 行に 1 つ書きます。オプションと値を空白で区切るもの（`--framework net11.0` など）は、2 行に分けます。 |
| `binlog-name` | いいえ | binlog を保存する artifact の名前です。既定は `build-binlog` です。1 回の実行で 2 度以上使うとき（matrix など）は、重ならない名前にします。 |

## すること

1. ビルドします。
2. テストします。失敗したテストとスキップしたテストを注釈に、テスト結果とカバレッジをジョブ サマリーに表示します。カバレッジは、テスト プロジェクトごとに表示します。ビルドが失敗したときは実行しません。
3. ビルドの binlog を、`build.binlog` というファイル名で artifact に保存します。ビルドやテストが失敗しても保存します。キャンセルしたときは保存しません。

binlog には、ビルドに使った環境変数やプロパティの値が入ります。public なリポジトリの artifact は、GitHub にログインしていれば誰でもダウンロードできるので、秘密の値を環境変数や `build-args` で渡さないでください。
