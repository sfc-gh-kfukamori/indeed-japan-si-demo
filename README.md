# Indeed Japan - Snowflake Intelligence Demo

Snowflake Intelligence を使って Indeed Japan の求人広告・採用データを自然言語で分析するデモプロジェクト。

## 概要

このリポジトリは、Snowflake Intelligence（Cortex Analyst + Cortex Search + Cortex Agents）のエンドツーエンドのデモ環境を構築するための SQL スクリプトと設定ファイルを含みます。

**デモシナリオ**: Indeed Japan の求人広告プラットフォームにおける以下の分析・検索

- **構造化データ分析（Cortex Analyst）**: インプレッション、クリック、応募、CPA、CTR 等の数値分析
- **非構造化データ検索（Cortex Search）**: 運用ガイド、料金プラン、導入事例、FAQ のドキュメント検索
- **採用パイプライン**: 応募 → 書類選考 → 面接 → 内定 → 入社
- **Agent Evaluation**: 回答品質の自動評価（正確性・一貫性・日本語品質）

## アーキテクチャ

```
┌──────────────────────────────────────────────────────┐
│               Snowflake Intelligence                  │
│          （自然言語 → SQL/Search → 回答・チャート）       │
├──────────────────────────────────────────────────────┤
│   Cortex Agent (INDEED_ANALYTICS_AGENT)               │
│   ├── instructions (日本語応答、サンプル質問 x8)         │
│   ├── tool 1: cortex_analyst_text_to_sql              │
│   │   └── Semantic View → SQL 実行 → 数値分析          │
│   └── tool 2: cortex_search                           │
│       └── ドキュメント検索 → ナレッジ回答                │
├──────────────────────────────────────────────────────┤
│   Semantic View (INDEED_ANALYTICS_SV)                 │
│   ├── 6 tables, 5 relationships, 5 metrics            │
│   ├── verified_queries (5件)                          │
│   └── synonyms + sample_values (日本語)               │
├──────────────────────────────────────────────────────┤
│   Cortex Search Service (INDEED_DOCUMENT_SEARCH)      │
│   ├── 5 PDF ドキュメント → 81 チャンク                  │
│   ├── 埋め込みモデル: snowflake-arctic-embed-m-v1.5    │
│   └── attributes: DOCUMENT_TITLE, DOCUMENT_CATEGORY   │
├──────────────────────────────────────────────────────┤
│   Star Schema (ダミーデータ)                           │
│   ├── Dim: 企業クライアント (500)                      │
│   ├── Dim: 職種カテゴリ (32)                           │
│   ├── Dim: 勤務地域 (47)                              │
│   ├── Bridge: 求人掲載 (5,123)                        │
│   ├── Fact: 求人パフォーマンス日次 (10,800)             │
│   └── Fact: 応募者選考 (8,000)                        │
└──────────────────────────────────────────────────────┘
```

## ディレクトリ構成

```
indeed-japan-si-demo/
├── README.md
├── sql/
│   ├── 01_create_tables.sql         # テーブル DDL（スタースキーマ）
│   ├── 02_insert_data.sql           # ダミーデータ生成（GENERATOR関数）
│   ├── 03_create_semantic_view.sql  # Semantic View 作成
│   ├── 04_create_agent.sql          # Cortex Agent 作成（Analyst + Search）
│   ├── 05_evaluation.sql            # Agent Evaluation 設定・実行
│   └── 06_create_cortex_search.sql  # Cortex Search Service 構築
├── config/
│   ├── indeed_analytics_sv.yaml     # Semantic View YAML 定義（フル版）
│   └── agent_evaluation_config.yaml # Evaluation 設定 YAML
├── scripts/
│   └── generate_pdfs.py             # PDF ドキュメント生成スクリプト
└── docs/
    ├── indeed_ad_operation_guide.pdf   # 広告運用ガイド
    ├── indeed_pricing_plans.pdf        # 料金プランガイド
    ├── indeed_success_stories.pdf      # 導入事例集
    ├── indeed_job_posting_guide.pdf    # 求人掲載ガイド
    └── indeed_faq.pdf                  # よくある質問集
```

## セットアップ手順

### 前提条件

- Snowflake アカウント（ACCOUNTADMIN ロール推奨）
- ウェアハウス（X-Small 以上）
- Cortex AI Functions が利用可能なリージョン
- Python 3.8+（PDF 生成時のみ。`reportlab` パッケージが必要）

### 実行順序

```sql
-- 1. テーブル作成
-- sql/01_create_tables.sql を実行

-- 2. ダミーデータ投入
-- sql/02_insert_data.sql を実行

-- 3. Semantic View 作成
-- sql/03_create_semantic_view.sql を実行

-- 4. Cortex Search 構築
-- sql/06_create_cortex_search.sql を実行
-- ※ 事前に docs/ 内のPDFをステージにアップロードしてください

-- 5. Cortex Agent 作成（Analyst + Search 統合）
-- sql/04_create_agent.sql を実行
-- ※ warehouse 名は自環境に合わせて変更してください

-- 6. (オプション) Agent Evaluation 実行
-- sql/05_evaluation.sql を実行
```

### PDF ドキュメントの準備

```bash
# PDF 生成（初回のみ）
pip install reportlab
python scripts/generate_pdfs.py

# Snowflake ステージへアップロード（Snowsight または SnowSQL から）
PUT 'file:///path/to/docs/indeed_ad_operation_guide.pdf' @INDEED_DEMO_DB.INDEED.DOCUMENTS AUTO_COMPRESS=FALSE;
PUT 'file:///path/to/docs/indeed_faq.pdf' @INDEED_DEMO_DB.INDEED.DOCUMENTS AUTO_COMPRESS=FALSE;
PUT 'file:///path/to/docs/indeed_job_posting_guide.pdf' @INDEED_DEMO_DB.INDEED.DOCUMENTS AUTO_COMPRESS=FALSE;
PUT 'file:///path/to/docs/indeed_pricing_plans.pdf' @INDEED_DEMO_DB.INDEED.DOCUMENTS AUTO_COMPRESS=FALSE;
PUT 'file:///path/to/docs/indeed_success_stories.pdf' @INDEED_DEMO_DB.INDEED.DOCUMENTS AUTO_COMPRESS=FALSE;
```

### 環境変数の変更

以下の値は自環境に合わせて変更してください：

| 項目 | デフォルト値 | 変更箇所 |
|------|-------------|---------|
| ウェアハウス名 | `COMPUTE_WH` | `04_create_agent.sql`, `06_create_cortex_search.sql` |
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

### 5. Cortex Search の構築手順

Cortex Search Service を構築するには、以下の3段階が必要です：

```
PDF → PARSE_DOCUMENT() → テキスト抽出 → チャンク分割 → テーブル格納 → Search Service
```

**重要なポイント**:

- **ステージの暗号化**: `PARSE_DOCUMENT` はクライアント側暗号化をサポートしないため、`ENCRYPTION = (TYPE = 'SNOWFLAKE_SSE')` を指定する
- **チャンク分割**: 段落単位（`\n\n` で分割）が検索精度とのバランスが良い
- **埋め込みモデル**: `snowflake-arctic-embed-m-v1.5` が自動選択される
- **TARGET_LAG**: ソーステーブル更新からインデックス反映までの許容遅延

```sql
CREATE CORTEX SEARCH SERVICE my_search
  ON search_column        -- 検索対象テキストカラム
  ATTRIBUTES attr1, attr2 -- フィルタリング用属性
  WAREHOUSE = my_wh
  TARGET_LAG = '1 hour'
  AS (SELECT ... FROM my_table);
```

### 6. Agent に Cortex Search ツールを追加する

Agent に Cortex Search を追加するには、`tools` に `type: "cortex_search"` のツールを定義し、`tool_resources` で Search Service を参照します：

```yaml
tools:
  - tool_spec:
      type: "cortex_analyst_text_to_sql"
      name: "sql_tool"
      description: "構造化データ分析ツール"
  - tool_spec:
      type: "cortex_search"
      name: "search_tool"
      description: "ドキュメント検索ツール"

tool_resources:
  sql_tool:
    semantic_view: "DB.SCHEMA.SV_NAME"
    execution_environment:
      type: "warehouse"
      warehouse: "COMPUTE_WH"
  search_tool:
    cortex_search_service: "DB.SCHEMA.SEARCH_SERVICE_NAME"
```

Agent は質問内容に応じて自動的にどちらのツールを使うか判断します。

### 7. 日本語識別子の取り扱い

Snowflake SQL 内で日本語のテーブル名・カラム名を使う場合、ダブルクォートで囲む必要があります：

```sql
-- OK
SELECT "企業名", "業種" FROM "企業クライアント";

-- NG（syntax error）
SELECT 企業名, 業種 FROM 企業クライアント;
```

### 8. Agent Evaluation のワークフロー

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

## ドキュメント一覧（Cortex Search 用）

| ファイル名 | タイトル | 内容 |
|-----------|---------|------|
| `indeed_ad_operation_guide.pdf` | 広告運用ガイド | CPC/CPA 最適化、入札戦略、KPI の見方 |
| `indeed_pricing_plans.pdf` | 料金プランガイド | Standard/Premium/Enterprise プラン比較 |
| `indeed_success_stories.pdf` | 導入事例集 | 5業種の具体的な成功事例と数値実績 |
| `indeed_job_posting_guide.pdf` | 求人掲載ガイド | 求人タイトル・給与・応募フォーム最適化 |
| `indeed_faq.pdf` | よくある質問集 | 料金、ポリシー、請求、審査に関する FAQ |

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
