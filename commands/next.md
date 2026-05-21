# Next: Phase単位の進捗管理 → 次の作業提示

ticket_index.md のPhase構成を読み取り、Phase単位で進捗を判定し、
次に取り組むべきPhaseとその中のチケットを提示する。

---

## Step 0: 未コミット変更のコミット

1. `git status` で未コミット変更を確認する
2. **変更がある場合**:
   - `git diff` と `git diff --staged` で変更内容を把握する
   - `git log --oneline -5` でコミットメッセージのスタイルを確認する
   - 変更内容に応じた適切なコミットメッセージを作成する
   - ステージング → コミットを実行する（Co-Authored-By 付き）
3. **変更がない場合**: そのまま Step 1 へ進む

> **注意**: `.env*` やシークレットを含むファイルはステージングしない。

---

## Step 1: ticket_index.md の特定

`$ARGUMENTS` でパスが指定されていればそれを使用。未指定の場合は以下のパターンで探索する（優先度順）:

1. `docs/ticketsYYYYMMDD*/ticket_index.md` — 日付付きフォルダ（最新日付を優先）
2. `codex/ticketsYYYYMMDD*/ticket_index.md` — codex配下
3. `docs/Ticket_index.md` — レガシー形式（フォールバック）

**複数存在する場合**: 最新日付のものを対象とする。全 ticket_index.md を一覧表示し、どれを対象にするかユーザーに確認してもよい。

---

## Step 2: Phase進捗の判定

ticket_index.md を Read し、「Phase 構成」テーブルと「チケット一覧」テーブルを解析する。

### 判定ロジック

各Phaseについて、所属チケットのステータスを集計:
- **Phase完了**: Phase内の全チケットが ✅
- **Phase進行中**: Phase内に 🔄 または一部 ✅ がある
- **Phase未着手**: Phase内の全チケットが ⬜
- **Phase着手可能**: 依存する前Phaseが全て完了済み、かつ自身は未着手

### アクティブPhaseの決定

1. 🔄 進行中のPhaseがあればそれがアクティブ
2. なければ、最初の着手可能な未着手Phaseがアクティブ
3. 全Phase完了なら「全完了」を報告

---

## Step 3: 直前の作業を完了マーク

1. 会話コンテキスト / git の最新変更から直前の完了作業を特定
2. **Strict チケットの場合（完了マーク前の spec gap チェック）**:
   - 完了マーク対象が strict モード対象（🔒/HIGH/auth/payment/migration 系）の場合、以下を確認
   - `/cr --spec <ticket-path>` の実行履歴を会話コンテキスト or git log から確認
   - **未実行の場合**: 警告 `⚠️ {ticket-id}: spec compliance check が未実行です。`/cr --spec {ticket-path}` で確認することを推奨` → ユーザーに続行可否を確認
   - **spec gap が残っている場合**: 警告 `⚠️ {ticket-id}: 受け入れ条件 N 件が未充足です` → 完了マークを保留してユーザーに修正/許容を確認
3. 該当チケットファイルの `- [ ]` → `- [x]` を更新
4. ticket_index.md のチケット一覧のステータスも ✅ に更新
5. Phase内の全チケットが ✅ になった場合、Phase構成テーブルのステータスも ✅ に更新
6. 判断がつかない場合はユーザーに1つだけ質問する

---

## Step 4: 次の作業をPhase単位で提示

### 提示フォーマット

```
## 📋 Phase 進捗

| Phase | ステータス | チケット | 概要 |
|-------|-----------|---------|------|
| Phase 1 | ✅ 完了 (3/3) | TR-001〜003 | Critical バグ修正 |
| Phase 2 | 🔴 次はここ (0/4) | TR-004〜007 | Security Hardening |
| Phase 3 | ⬜ 未着手 (0/2) | TR-008〜009 | Bug Fixes |

## 🎯 次のPhase: Phase 2

**概要**: Security Hardening
**並列可否**: 全て並列

### 対象チケット

1. **TR-004**: Sentry エラー報告統合 (M, ⬜)
2. **TR-005**: レート制限強化 (M, ⬜)
3. **TR-006**: テナント分離強化 (M, ⬜)
4. **TR-007**: 入力バリデーション修正 (S, ⬜)

---
💡 次のアクション: `/ko docs/tickets20260321/ticket_index.md Phase 2`
```

---

## Step 5: 全Phase完了時のリリース提案

全Phaseが完了（未着手チケット0件）の場合、以下のリリース提案を行う。

### 5-0. 実装検証（ticket-verify）の実行推奨

リリース提案の前に、まだ `/ticket-verify` が未実行の場合は推奨する:

```
全 Phase が完了しました。リリース前に実装検証を実行することを推奨します:
  /ticket-verify docs/tickets{YYYYMMDD}/

検証済み、またはスキップする場合は `/next --skip-verify` で続行してください。
```

実行履歴は `codex/{YYYYMMDD}_verification_report.md` の存在で判定する。

- **検証レポートあり** または `--skip-verify` 指定時: Step 5-1 へ進む
- **検証レポートなし** かつ `--skip-verify` なし: 上記推奨を表示してユーザー判断を仰ぐ

### 5-1. バンプ種別の自動判定

最新のバージョンタグ（`v*`）から現在の HEAD までのコミットメッセージを解析し、バンプ種別を判定する:

```bash
# 最新タグを取得
LAST_TAG=$(git tag --sort=-v:refname | grep -E '^v[0-9]' | head -1)

# コミットメッセージを解析
git log --format='%s' ${LAST_TAG}..HEAD
```

**判定ルール**:
- `BREAKING` または `!:` を含むコミット → **major**
- `feat(` または `feat:` で始まるコミット → **minor**
- それ以外（`fix:`, `refactor:`, `docs:` 等のみ） → **patch**

### 5-2. リリース提案の出力

バンプ種別を判定したら、**バージョンバンプ → コミット → タグ → push を一括で実行するコマンド**を提案する。
ユーザーが「やって」と言えばそのまま実行できる形にする。

```
## 🚀 リリース提案

全チケット完了。リリース準備が整っています。

### バンプ種別: minor（自動判定）

**判定根拠**（v1.0.0..HEAD）:
- feat(VER-006): /help ヘルプサイト基盤
- feat(VER-007~010): /help コンテンツページ群
- feat(VER-011): サイドバー・ログイン画面にヘルプリンク追加

### 実行コマンド（コピペ可）

npm version minor -m "release: v%s" && git push origin main --tags

### 内訳
1. `npm version minor` → package.json を 1.0.0 → 1.1.0 に更新、コミット + タグ `v1.1.0` を自動作成
2. `git push origin main --tags` → コミットとタグをリモートにプッシュ → Vercel 自動デプロイ

💡 「やって」で上記を実行します。patch/major の場合は `npm version patch` / `npm version major` に読み替え。
```

**重要**: `npm run release` スクリプトが存在する場合はそちらを優先提案する。
存在しない場合は `npm version {bump} && git push` を提案する。
いずれの場合も、**push コマンドまで含めた一括実行可能な形で提示する**こと。

### 5-3. リリース不要の判定

以下の場合はリリース提案をスキップする:
- 全チケットが `docs:` のみのコミットで構成される場合
- ticket_index.md のタイトルに「調査」「分析」「レポート」等の非実装ワードが含まれる場合

その場合は「リリース不要（ドキュメント/調査のみ）」と報告する。

---

## フォールバック

Phase構成テーブルがない ticket_index.md の場合は、チケット一覧から優先度ベースで提示する:

- **High**: 他チケットが依存 / セキュリティ / 基盤系
- **Medium**: High 完了後に着手できる / 機能実装系
- **Low**: 単独完結 / ドキュメント / DevOps系

---

## 注意事項

- ticket_index.md 自体はチケットとして扱わない（管理ファイル）
- レポートファイル（`phase1_recon.md` 等）もチケットとして扱わない
- チケットかどうかは `- [ ]` / `- [x]` の存在で判断する
