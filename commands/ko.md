# Task Kickoff（Phase対応）

作業を開始します。

## タスク

$ARGUMENTS

## 実行手順

### 0. 入力の解析

引数を解析して実行モードを判定する:

- **Phase指定モード**: `<ticket_index.mdパス> Phase N` → Phase単位で実行
  - 例: `/ko docs/tickets20260321/ticket_index.md Phase 2`
- **直接タスクモード**: 上記以外 → 自由記述のタスクを実行

Phase指定モードの場合は Step 0-1 へ。直接タスクモードの場合は Step 1 へ。

### 0-1. Phase指定モード: チケット特定

1. 指定された ticket_index.md を Read する
2. Phase構成テーブルから対象Phaseのチケット一覧を取得する
3. 各チケットファイルを Read して「作業内容」セクションを把握する
4. 前提Phaseが完了済みであることを確認する（未完了なら警告してユーザーに確認）

### 0-2. Strict モード判定（Phase指定モード時）

各チケットについて、以下のいずれかに該当する場合 **strict モードを自動発動** する。
strict モード対象チケットがあれば、その旨をユーザーに報告してから着手する。

**自動発動条件**:

- チケットファイルに `🔒` マーカーがある（DB/migration 系、既存 MIGRATION-CHECK 連携）
- チケットの優先度が `HIGH`
- チケット本文・対象ファイル・受け入れ条件のいずれかに以下のキーワードが含まれる（大文字小文字無視）:
  - 認証・決済系: `auth`, `clerk`, `supabase auth`, `stripe`, `payment`, `subscription`, `webhook`
  - シークレット・トークン系: `secret`, `token`, `api key`, `webhook secret`
  - データ層: `migration`, `prisma`, `supabase db`, `rls`, `policy`, `schema`

**明示フラグ**:

- `--strict`: 全チケットに対して strict モードを強制発動
- `--no-strict`: 自動発動を抑制（軽微な変更で品質コストを払いたくない場合）
- `--fresh`: `superpowers:subagent-driven-development` に完全委譲（重い品質モード、オプトイン）
  - implementer + spec-reviewer + code-quality-reviewer の3 subagent を per-task で dispatch
  - 超重要チケット用、token コストが大きい

判断に迷ったら **付ける側に倒す**（false positive の方が false negative より害が少ない）。

### 1. タスクの分解

TodoWrite でタスクをサブタスクに分解する。各サブタスクは独立して完結できる単位にする。

**Phase指定モードの場合**: 各チケットの「作業内容」のチェックボックスをサブタスクとして取り込む。

**Strict モード時の追加**: 「受け入れ条件」セクションのチェックボックス項目も **1条件 = 1 todo** として TodoWrite に個別登録する。実装中に視覚的に進捗追跡することで抜け漏れを防ぐ。

### 2. 並列実行の判断

- **Phase構成で「全て並列」**: Agent Teams（サブエージェント）で全チケットを並列実行する
- **Phase構成で「単独」**: 順次実行する
- **直接タスクモード**: サブタスク間の依存関係で判断する

### 3. 実装 → コードレビューのサイクル

各サブタスクの実装が完了したら、以下の優先順位でコードレビューを実施する：

#### 3-strict. Strict モード時の追加レビュー（通常レビューの前）

strict モード対象のチケットでは、通常のコードレビュー（下記の優先順位）に入る前に
以下を **必ず** 実行する。superpowers の subagent-driven-development が持つ
「self-review + spec compliance review」の本質を取り込んだ軽量実装。

1. **Self-review**: 直前の diff を Claude 自身で観点別に確認:
   - **Completeness**: 受け入れ条件を全て満たしたか（`-strict` で TodoWrite に展開した条件と照合）
   - **Quality**: 命名・可読性・YAGNI 違反なし
   - **Discipline**: 既存パターン遵守、過剰実装なし、Surgical Changes（無関係箇所を触っていない）
   - **Testing**: テストが実装に追従しているか
2. **Spec compliance check**: `/cr --spec <チケットパス>` を **自動呼び出し** する
   - チケットの受け入れ条件 vs 実際の git diff を照合
   - missing / extra / misunderstanding を検出
   - Critical（spec gap）が出たら修正→再 spec check のループ（Critical=0 まで）
3. その後、通常の Step 3（コードレビュー優先順）に進む

`--fresh` モード時は上記 1-3 を全て `superpowers:subagent-driven-development` に委譲する
（implementer + spec-reviewer + code-quality-reviewer を per-task で fresh dispatch）。

#### 通常モードのレビュー優先順位（上から順に確認）

#### コードレビュー優先順位（上から順に確認）

1. **claude-code-harness** が有効なプロジェクトの場合
   - harness のレビューシステムを使用する
   - `.claude/settings.json` に `enabledPlugins` で harness が有効化されているか確認

2. **Codex プラグイン** (`openai/codex-plugin-cc`) が使える場合
   - **重要: `mcp__codex-cli__review` MCP ツールを直接呼ばないこと。必ず Skill ツールで呼ぶ。**
   - `Skill(skill: "codex:review", args: "--wait")` でプラグインレビューを実行する
   - アーキテクチャ変更時は `Skill(skill: "codex:adversarial-review", args: "--wait")` を使用する

3. **上記いずれもない場合（フォールバック）**
   - `code-review` エージェントを使用してコードレビューを実施する

### 4. レビュー指摘の対応

コードレビューで指摘された問題を修正してから次のサブタスクに進む。
軽微な指摘はまとめて対応しても良いが、重大な問題は即時修正する。

### 5. 完了確認

全サブタスク完了後:

1. TodoWrite で完了状態を確認する
2. **Strict モードの場合（完了マーク前の検証）**:
   - spec compliance check の結果を確認: Critical（spec gap）が残っていれば完了マーク禁止
   - 受け入れ条件 todo（Step 1 で展開したもの）が全て完了しているか確認
   - 不充足があればユーザーに警告し、追加修正の判断を仰ぐ
3. **Phase指定モードの場合**:
   - 各チケットファイルのチェックボックスを `[x]` に更新する
   - ticket_index.md のチケット一覧ステータスを ✅ に更新する
   - Phase内の全チケットが完了した場合、Phase構成テーブルのステータスも ✅ に更新する
4. タスク全体の完了を報告する
5. `/next` の実行を提案する

---

## 使い方

```
/ko <タスク内容>                              → 直接タスクモード
/ko <ticket_index.mdパス> Phase N             → Phase指定モード（strict 自動判定）
/ko <ticket_index.mdパス> Phase N --strict    → 強制 strict
/ko <ticket_index.mdパス> Phase N --no-strict → 自動発動を抑制
/ko <ticket_index.mdパス> Phase N --fresh     → superpowers:subagent-driven-development に委譲
```
