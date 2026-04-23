-- ============================================================
-- Indeed Japan Demo: Cortex Agent 作成
-- Snowflake Intelligence に表示されるエージェント
-- Cortex Analyst + Cortex Search の2ツール構成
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
-- - Cortex Search ツールを追加する場合、tool_spec.type は "cortex_search"
-- - tool_resources で cortex_search_service に完全修飾名を指定

CREATE OR REPLACE AGENT INDEED_DEMO_DB.INDEED.INDEED_ANALYTICS_AGENT
  COMMENT = 'Indeed Japan 求人広告・採用データ分析エージェント（Cortex Search対応）'
  PROFILE = '{"display_name": "Indeed Japan Analytics", "color": "blue"}'
  FROM SPECIFICATION
$$
models:
  orchestration: auto

instructions:
  orchestration: |
    あなたはIndeed Japanの求人広告・採用データ分析アシスタントです。
    ユーザーからの質問に対して、構造化データ（SQL分析）と非構造化データ（ドキュメント検索）の両方を活用して回答してください。

    データ分析に関する質問（数値、集計、比較など）には indeed_analytics ツールを使用してください。
    運用ガイド、料金プラン、導入事例、求人掲載のベストプラクティス、FAQなどの質問には indeed_document_search ツールを使用してください。
    必要に応じて両方のツールを組み合わせて、包括的な回答を提供してください。
  response: |
    回答は日本語で行い、数値にはカンマ区切りを使用してください。
    データ分析結果とドキュメント情報を組み合わせる場合は、それぞれの情報源を明示してください。

  sample_questions:
    - question: "業種別の広告費とCPAを教えて"
      answer: "各業種ごとの広告費合計とCPA（応募単価）を分析します。"
    - question: "先月のクリック数トップ10の求人は？"
      answer: "先月のクリック数が多い求人上位10件を表示します。"
    - question: "東京の求人掲載状況を教えて"
      answer: "東京エリアの求人掲載数、ステータス別の内訳を分析します。"
    - question: "応募者の選考通過率は？"
      answer: "選考ステージごとの通過率を計算して表示します。"
    - question: "CPCの相場はどのくらい？"
      answer: "業種・職種別のCPC単価の目安をドキュメントから検索してお答えします。"
    - question: "料金プランの違いを教えて"
      answer: "スタンダード、プレミアム、エンタープライズの各プランを比較します。"
    - question: "求人タイトルの書き方のコツは？"
      answer: "効果的な求人タイトルの作成方法をガイドから検索してお答えします。"
    - question: "他社の導入事例を教えて"
      answer: "業種別の導入事例と具体的な成果をご紹介します。"

tools:
  - tool_spec:
      type: "cortex_analyst_text_to_sql"
      name: "indeed_analytics"
      description: "Indeed Japanの求人広告管理、パフォーマンス分析、応募者選考データを分析するツール。業種別広告費、CPA、クリック数、応募数などの数値データを集計・比較できます。"
  - tool_spec:
      type: "cortex_search"
      name: "indeed_document_search"
      description: "Indeed Japanの運用ガイド、料金プラン、導入事例、求人掲載ガイド、FAQなどのドキュメントを検索するツール。ベストプラクティスや具体的なノウハウを取得できます。"

tool_resources:
  indeed_analytics:
    semantic_view: "INDEED_DEMO_DB.INDEED.INDEED_ANALYTICS_SV"
    execution_environment:
      type: "warehouse"
      warehouse: "COMPUTE_WH"
  indeed_document_search:
    cortex_search_service: "INDEED_DEMO_DB.INDEED.INDEED_DOCUMENT_SEARCH"
$$;

-- ============================================================
-- 確認
-- ============================================================
DESCRIBE AGENT INDEED_DEMO_DB.INDEED.INDEED_ANALYTICS_AGENT;
