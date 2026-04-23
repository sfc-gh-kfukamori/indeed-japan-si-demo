# Indeed Japan - Snowflake Intelligence Demo

Snowflake Intelligence を使って Indeed Japan の求人広告・採用データを自然言語で分析するデモプロジェクト。

## 概要

このリポジトリは、Snowflake Intelligence（旧 Snowflake Cortex Analyst + Cortex Agents）のエンドツーエンドのデモ環境を構築するための SQL スクリプトと設定ファイルを含みます。

**デモシナリオ**: Indeed Japan の求人広告プラットフォームにおける以下のデータ分析
- **求人管理・広告運用**: インプレッション、クリック、応募、CPA、CTR
- **採用パイプライン**: 応募 → 書類選考 → 面接 → 内定 → 入社
- **営業・収益分析**: 企業クライアント別、業種別、地域別の分析

## アーキテクチャ

```
┌─────────────────────────────────────────────────┐
│              Snowflake Intelligence              │
│          （自然言語 → SQL → 回答・チャート）         │
├─────────────────────────────────────────────────┤
│   Cortex Agent (INDEED_ANALYTICS_AGENT)          │
│   ├── instructions (日本語応答、サンプル質問)       │
│   └── tool: cortex_analyst_text_to_sql           │
├─────────────────────────────────────────────────┤
│   Semantic View (INDEED_ANALYTICS_SV)            │
│   ├── 6 tables, 5 relationships, 5 metrics       │
│   ├── verified_queries (5件)                     │
│   └── synonyms + sample_values (日本語)          │
├─────────────────────────────────────────────────┤
│   Star Schema (ダミーデータ)                      │
│   ├── Dim: 企業クライアント (500)                 │
│   ├── Dim: 職種カテゴリ (32)                      │
│   ├── Dim: 勤務地域 (47)                         │
│   ├── Bridge: 求人掲載 (5,123)                   │
│   ├── Fact: 求人パフォーマンス日次 (10,800)        │
│   └── Fact: 応募者選考 (8,000)                   │
└─────────────────────────────────────────────────┘
```

## ディレクトリ構成

```
indeed-japan-si-demo/
├── README.md
├── sql/
│   ├── 01_create_tables.sql      # テーブル DDL（スタースキーマ）
│   ├── 02_insert_data.sql        # ダミーデータ生成（GENERATOR関数）
│   ├── 03_create_semantic_view.sql  # Semantic View 作成
│   ├── 04_create_agent.sql       # Cortex Agent 作成
│   └── 05_evaluation.sql         # Agent Evaluation 設定・実行
└── config/
    ├── indeed_analytics_sv.yaml  # Semantic View YAML 定義（フル版）
    └── agent_evaluation_config.yaml  # Evaluation 設定 YAML
```

## セットアップ手順

### 前提条件

- Snowflake アカウント（ACCOUNTADMIN ロール推奨）
- ウェアハウス（X-Small 以上）
- Cortex AI Functions が利用可能なリージョン

### 実行順序

```sql
-- 1. テーブル作成
-- sql/01_create_tables.sql を実行

-- 2. ダミーデータ投入
-- sql/02_insert_data.sql を実行

-- 3. Semantic View 作成
-- sql/03_create_semantic_view.sql を実行

-- 4. Cortex Agent 作成
-- sql/04_create_agent.sql を実行
-- ※ warehouse 名は自環境に合わせて変更してください

-- 5. (オプション) Agent Evaluation 実行
-- sql/05_evaluation.sql を実行
```

### 環境変数の変更

以下の値は自環境に合わせて変更してください：

| 項目 | デフォルト値 | 変更箇所 |
|------|-------------|---------|
| ウェアハウス名 | `COMPUTE_WH` | `04_create_agent.sql` |
| データベース名 | `INDEED_DEMO_DB` | 全ファイル |
| スキーマ名 | `INDEED` | 全ファイル |

## 技術的なポイント

### 1. Semantic View の作成方法

Snowflake では Semantic View を DDL（`CREATE SEMANTIC VIEW`）で直接作成できますが、YAML ベースの定義を使う場合は以下のシステム関数を利用します：

```sql
-- YAML からの自動生成
SELECT SYSTEM$CORTEX_ANALYST_FAST_GENERATION('{ "tables": [...] }');

-- YAML からの Semantic View 作成
SELECT SYSTEM$CREATE_SEMANTIC_VIEW_FROM_YAML('DB.SCHEMA.SV_NAME', $$<yaml>$$, FALSE);
```

**FastGen（自動生成）の特徴**:
- 日本語テーブル名・カラム名をローマ字に自動変換（例: `企業クライアント` → `QIYEKURAIANTO`）
- synonyms、description を自動付与
- relationships を外部キーから推定

### 2. Semantic View で metrics に data_type は使えない

```yaml
# NG: metrics に data_type を指定するとエラー
metrics:
  - name: TOTAL_AD_SPEND
    expr: SUM("広告費用")
    data_type: NUMBER    # ← エラー！

# OK: metrics には name, expr, description, synonyms のみ
metrics:
  - name: TOTAL_AD_SPEND
    expr: SUM("広告費用")
    description: 広告費合計
```

`data_type` は dimensions、facts、time_dimensions でのみ使用可能です。

### 3. Cortex Agent の仕様フォーマット

Agent の仕様（FROM SPECIFICATION）は JSON と YAML の両方をサポートしますが、 **`sample_questions` は YAML 形式でのみ使用可能**です。

```yaml
# sample_questions は instructions の下にネストする
instructions:
  orchestration: "..."
  response: "..."
  sample_questions:        # ← instructions 配下に配置
    - question: "..."
      answer: "..."
```

また、`$$` デリミタを使用してください（`$spec$` は構文エラーになります）。

### 4. Agent に warehouse を明示指定する

Snowflake Intelligence の UI から使う場合は warehouse が自動選択されますが、 **Evaluation 実行時は `tool_resources` で warehouse を明示指定**する必要があります。

```yaml
tool_resources:
  indeed_analytics:
    semantic_view: "DB.SCHEMA.SV_NAME"
    execution_environment:
      type: "warehouse"
      warehouse: "COMPUTE_WH"    # ← 必須（Evaluation時）
```

### 5. 日本語識別子の取り扱い

Snowflake SQL 内で日本語のテーブル名・カラム名を使う場合、ダブルクォートで囲む必要があります：

```sql
-- OK
SELECT "企業名", "業種" FROM "企業クライアント";

-- NG（syntax error）
SELECT 企業名, 業種 FROM 企業クライアント;
```

### 6. Agent Evaluation のワークフロー

```
テーブル作成 → Dataset作成 → YAML設定 → ステージ → 実行 → 結果確認
                    ↓
    SYSTEM$CREATE_EVALUATION_DATASET()
                                        ↓
                            EXECUTE_AI_EVALUATION('START', ...)
                                                    ↓
                                    GET_AI_EVALUATION_DATA()
```

**評価メトリクス**:
- `answer_correctness`: ground truth との回答一致度（0.0〜1.0）
- `logical_consistency`: 論理的一貫性（reference-free、0.0〜1.0）
- カスタムメトリクス: LLM ジャッジによる独自評価（例: 日本語回答品質）

**注意点**:
- YAML に `dataset:` ブロックを含めると毎回 Dataset を再作成しようとするため、2回目以降は `dataset:` ブロックを削除するか、Dataset 名を変更する
- `USE DATABASE` / `USE SCHEMA` を事前に実行しないと `No current database` エラーが発生

## Evaluation 結果例

| 質問 | 回答正確性 | 論理的一貫性 | 日本語品質 |
|------|-----------|-------------|-----------|
| 正社員の求人はいくつある？ | 1.00 | 1.00 | 9.0 |
| 東京都の求人数と応募数は？ | 1.00 | 1.00 | 10.0 |
| 選考ステータス別の応募者数を見せて | 1.00 | 1.00 | 10.0 |
| 広告費が多い企業トップ10は？ | 1.00 | 1.00 | 10.0 |
| スポンサード求人と通常求人のCPA比較 | 1.00 | 0.67 | 9.5 |
| 業種別の広告費とCPAを教えて | 0.67 | 0.67 | 9.5 |
| プレミアムプランの企業の広告パフォーマンスは？ | 0.67 | 1.00 | 9.0 |

## ライセンス

MIT License
