# Addons

このディレクトリのアドオンは `.gitignore` で除外されています。
クローン後、以下の手順で復元してください。

## 必要なアドオン

| アドオン | バージョン | 配置先 | 入手元 |
|---|---|---|---|
| card-framework | 1.3.3 | `addons/card-framework/` | https://github.com/chun92/card-framework |
| Gut | 9.6.0 | `addons/gut/` | https://github.com/bitwes/Gut |

## 復元手順

### card-framework

1. https://github.com/chun92/card-framework/releases から `card-framework-v1.3.3-full.zip`（または同等のリリース）をダウンロード
2. zip内の `addons/card-framework/` をこのプロジェクトの `addons/card-framework/` に配置

### Gut

以下のいずれかの方法で:

- **AssetLib**: Godotエディタの AssetLib タブで "Gut" を検索してインストール
- **GitHub**: https://github.com/bitwes/Gut のリリース v9.6.0 から取得し、`addons/gut/` に配置

## 確認

復元後、Godotエディタで `Project > Project Settings > Plugins` を開き、両アドオンを **Enable** にしてください。
