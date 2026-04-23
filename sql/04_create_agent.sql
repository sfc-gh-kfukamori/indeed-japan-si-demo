-- ============================================================
-- Indeed Japan Demo: Cortex Agent 作成
-- Snowflake Intelligence に表示されるエージェント
-- ============================================================

USE DATABASE INDEED_DEMO_DB;
USE SCHEMA INDEED;

-- ============================================================
-- Cortex Agent 作成
-- ============================================================
-- 重要: Snowflake Intelligence UI に表示するには Agent オブジェクトが必要。
-- Semantic View だけでは Cortex Analyst には表示されるが、
-- Snowflake Intelligence のエージェント一覧には表示されない。
--
-- 技術ポイント:
-- - spec は YAML 形式を使用（JSON では sample_questions が非対応）
-- - sample_questions は instructions 配下にネストする
-- - tool_resources で warehouse を明示指定（Evaluation 実行時に必要）
-- - $$ デリミタを使用（$spec$ は構文エラーになる）

CREATE OR REPLACE AGENT INDEED_DEMO_DB.INDEED.INDEED_ANALYTICS_AGENT
  COMMENT = 'Indeed Japan 求人広告・採用データ分析エージェント'
  PROFILE = '{"display_name": "Indeed Japan Analytics", "color": "blue"}'
  FROM SPECIFICATION
$$
models:
  orchestration: auto

instructions:
  orchestration: >
    あなたはIndeed Japanの求人広告・採用データ分析アシスタントです。
    企業クライアントの求人掲載、広告パフォーマンス（インプレッション、クリック、応募、CPA）、
    応募者の選考プロセスに関する質問に日本語で回答してください。
  response: >
    回答は日本語で行い、数値にはカンマ区切りを使用してください。
    金額は円単位で表示してください。
  sample_questions:
    - question: "業種別の広告費とCPAを教えて"
      answer: "各業種ごとの広告費合計とCPA（応募単価）を分析します。"
    - question: "東京都の求人数と応募数は？"
      answer: "東京都に掲載されている求人数と応募数を集計します。"
    - question: "選考ステータス別の応募者数を見せて"
      answer: "応募から入社までの各選考ステータスの件数を表示します。"
    - question: "月別の広告費用推移は？"
      answer: "月ごとの広告費用、クリック数、応募数の推移を分析します。"
    - question: "広告費が多い企業トップ10は？"
      answer: "広告費用の合計が多い企業上位10社を表示します。"
    - question: "正社員の求人はいくつある？"
      answer: "雇用形態が正社員の求人掲載数を集計します。"
    - question: "スポンサード求人と通常求人のCPA比較"
      answer: "スポンサード求人フラグ別にCPAを比較分析します。"
    - question: "プレミアムプランの企業の広告パフォーマンスは？"
      answer: "契約プランがプレミアムの企業の広告実績を分析します。"

tools:
  - tool_spec:
      type: "cortex_analyst_text_to_sql"
      name: "indeed_analytics"
      description: >
        Indeed Japanの求人広告管理、採用パイプライン、営業収益に関するデータを分析します。
        企業クライアント情報、求人掲載、広告パフォーマンス（インプレッション、クリック、
        応募、CPA、CTR）、応募者選考プロセス、勤務地域、職種カテゴリなどのデータをクエリできます。

tool_resources:
  indeed_analytics:
    semantic_view: "INDEED_DEMO_DB.INDEED.INDEED_ANALYTICS_SV"
    execution_environment:
      type: "warehouse"
      warehouse: "COMPUTE_WH"
$$;

-- ============================================================
-- 確認
-- ============================================================
DESCRIBE AGENT INDEED_DEMO_DB.INDEED.INDEED_ANALYTICS_AGENT;
