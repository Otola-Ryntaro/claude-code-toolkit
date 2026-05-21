# claude-code-toolkit

[Claude Code](https://docs.claude.com/en/docs/claude-code) で個人開発を回すための、スキル＋スラッシュコマンドの実用セットです。

[`claude-skill-first-action`](https://github.com/Otola-Ryntaro/claude-skill-first-action) が呼び出す依存スキル / コマンド一式が含まれているので、first-action と合わせて入れることをおすすめします（単独でも使えます）。

## 同梱物

### Skills (`skills/`)

| 名前 | 役割 | 起動方法 |
|------|------|---------|
| **ticket-gen** | 成果レポートを読み取り、作業チケットに分解・`ticket_index.md` を自動生成 | `/ticket-gen <レポートパス>` |

### Slash Commands (`commands/`)

| 名前 | 役割 | 起動方法 |
|------|------|---------|
| **ko** | チケット単位 / Phase 単位の作業キックオフ。Strict モード自動判定付き | `/ko <ticket_index.md> Phase N` または `/ko <自由記述>` |
| **next** | `ticket_index.md` の Phase 進捗を判定し、次に取り組むべき Phase を提示 | `/next [ticket_index.md]` |
| **cr** | 直近差分の Code Review。Critical / Major / Minor を整理し、`--spec` でチケット受入条件との照合も可能 | `/cr` または `/cr --spec <ticket>` |

## 想定ワークフロー

```
レポート (codex/, docs/) を用意
   ↓
/ticket-gen <レポート>          ← 本リポの skill
   ↓
ticket_index.md + 個別チケット生成
   ↓
/ko <ticket_index.md> Phase 1   ← 本リポの command
   ↓
実装
   ↓
/cr                             ← 本リポの command（自己レビュー）
   ↓
/next <ticket_index.md>         ← 本リポの command（次フェーズ提示）
   ↓
Phase 2, 3, ... と繰り返し
```

[claude-skill-first-action](https://github.com/Otola-Ryntaro/claude-skill-first-action) を使うと、上記のうち「レポート用意」より前のフェーズ（要件定義・GitHub 偵察・スキル推奨）も自動化されます。

## インストール

### 一括インストール（推奨）

```bash
git clone https://github.com/Otola-Ryntaro/claude-code-toolkit.git
cd claude-code-toolkit
bash install.sh
```

`install.sh` は `skills/` 配下を `~/.claude/skills/` へ、`commands/` 配下を `~/.claude/commands/` へコピーします。既存ファイルがある場合は確認を求めます。

### 手動インストール

```bash
git clone https://github.com/Otola-Ryntaro/claude-code-toolkit.git
mkdir -p ~/.claude/skills ~/.claude/commands

# Skills
cp -r claude-code-toolkit/skills/ticket-gen ~/.claude/skills/

# Commands
cp claude-code-toolkit/commands/ko.md      ~/.claude/commands/
cp claude-code-toolkit/commands/next.md    ~/.claude/commands/
cp claude-code-toolkit/commands/cr.md      ~/.claude/commands/
```

インストール後、Claude Code を再起動すれば `/ticket-gen` `/ko` `/next` `/cr` が認識されます。

## 個別利用

すべて独立して動きます。`/cr` だけ欲しい、`/next` だけ欲しい、というケースでは該当ファイルだけコピーすればOKです。ただし `ko` / `next` は `ticket-gen` が生成する `ticket_index.md` 構造を前提としているため、組み合わせ前提です。

## オプション依存

以下が併用環境に入っていると一部機能（spec-reviewer 連携など）がフル稼働します。なくても基本機能は動作します。

- [`superpowers`](https://github.com/anthropics/claude-code) 系スキル群（spec-reviewer など）
- `codex-second-opinion` / `codex:*` プラグイン

## 関連リポジトリ

- [claude-skill-first-action](https://github.com/Otola-Ryntaro/claude-skill-first-action) — 新規プロジェクトの 0→1 立ち上げを自動化するスキル。本リポと組み合わせて利用。

## ライセンス

[MIT License](LICENSE)

## 著作者

音良林太郎 ([@Otola_ryntaro](https://x.com/Otola_ryntaro))
