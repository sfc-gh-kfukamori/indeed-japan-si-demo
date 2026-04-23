-- ============================================================
-- Indeed Japan Demo: Agent Evaluation 設定・実行
-- Cortex Agent の回答精度と品質を自動評価
-- ============================================================

USE DATABASE INDEED_DEMO_DB;
USE SCHEMA INDEED;

-- ============================================================
-- Step 1: Evaluation データセットテーブル作成
-- ============================================================
-- input_query: エージェントへの質問
-- ground_truth: 期待される回答（VARIANT型、ground_truth_output キー必須）

CREATE OR REPLACE TABLE AGENT_EVALUATION_DATA (
    INPUT_QUERY VARCHAR,
    GROUND_TRUTH VARIANT
);

INSERT INTO AGENT_EVALUATION_DATA (INPUT_QUERY, GROUND_TRUTH)
SELECT column1, PARSE_JSON(column2)
FROM VALUES
('正社員の求人はいくつある？',
 '{"ground_truth_output": "正社員の求人数は2,511件です。"}'),
('東京都の求人数と応募数は？',
 '{"ground_truth_output": "東京都の求人数は1,745件、応募数合計は6,249件です。"}'),
('選考ステータス別の応募者数を見せて',
 '{"ground_truth_output": "選考ステータス別の応募者数: 不合格2,431件、書類通過1,231件、内定942件、一次面接815件、入社799件、辞退623件、二次面接595件、最終面接564件。"}'),
('広告費が多い企業トップ10は？',
 '{"ground_truth_output": "広告費上位10社: 1位フロンティアワークス(5,464,278円)、2位フロンティアカンパニー(2,942,332円)、3位マルチプランニング(2,529,686円)、4位リンクフーズ(2,187,309円)、5位メディカルコーポレーション(2,180,045円)。"}'),
('業種別の広告費とCPAを教えて',
 '{"ground_truth_output": "業種別の広告費とCPA上位: コンサルティング(広告費13,236,881円、CPA 5,831円)、広告・メディア(6,390,948円、CPA 4,272円)、エネルギー(5,567,832円、CPA 4,183円)。"}'),
('スポンサード求人と通常求人のCPA比較',
 '{"ground_truth_output": "スポンサード求人のCPAは3,992円（広告費52,121,248円、応募13,057件）、通常求人のCPAは3,944円（広告費15,108,816円、応募3,831件）。"}'),
('プレミアムプランの企業の広告パフォーマンスは？',
 '{"ground_truth_output": "プレミアムプランの企業は36社。総インプレッション4,007,022回、総クリック数156,947回、総応募数5,757件、総広告費25,989,087円。"}'),
('月別の広告費用推移は？',
 '{"ground_truth_output": "月別広告費用推移: 2026年1月6,942,072円、2月20,805,258円、3月23,326,497円、4月16,156,237円。1月から3月にかけて増加傾向。"}'),
('全企業の契約プラン別の企業数は？',
 '{"ground_truth_output": "契約プラン別企業数: スタンダード244社、プレミアム164社、エンタープライズ92社。合計500社。"}'),
('応募者の年齢層分布は？',
 '{"ground_truth_output": "応募者年齢層分布: 20代後半1,179人、40代前半1,177人、20代前半1,165人、30代前半1,154人、50代以上1,119人、30代後半1,116人、40代後半1,090人。合計8,000人。"}');

-- ============================================================
-- Step 2: Dataset オブジェクト作成
-- ============================================================
-- 注意: SYSTEM$CREATE_EVALUATION_DATASET で Snowflake Dataset を作成。
-- ground_truth カラムは VARIANT 型で ground_truth_output キーを含む必要がある。

CALL SYSTEM$CREATE_EVALUATION_DATASET(
  'Cortex Agent',
  'INDEED_DEMO_DB.INDEED.AGENT_EVALUATION_DATA',
  'INDEED_DEMO_DB.INDEED.INDEED_AGENT_EVALSET',
  OBJECT_CONSTRUCT(
    'query_text', 'INPUT_QUERY',
    'ground_truth', 'GROUND_TRUTH'
  )
);

-- ============================================================
-- Step 3: Evaluation 設定 YAML をステージにアップロード
-- ============================================================
-- YAML ファイルフォーマットとステージを作成

CREATE OR REPLACE FILE FORMAT YAML_FILE_FORMAT
  TYPE = 'CSV'
  FIELD_DELIMITER = NONE
  RECORD_DELIMITER = '\n'
  SKIP_HEADER = 0
  FIELD_OPTIONALLY_ENCLOSED_BY = NONE
  ESCAPE_UNENCLOSED_FIELD = NONE;

CREATE OR REPLACE STAGE EVALUATION_CONFIG
  FILE_FORMAT = YAML_FILE_FORMAT;

-- ローカルから YAML をアップロード
-- config/agent_evaluation_config.yaml を使用
PUT file:///path/to/agent_evaluation_config.yaml
  @INDEED_DEMO_DB.INDEED.EVALUATION_CONFIG
  AUTO_COMPRESS=FALSE OVERWRITE=TRUE;

-- ============================================================
-- Step 4: Evaluation 実行
-- ============================================================
-- 重要: USE DATABASE / USE SCHEMA を事前に実行すること。
-- セッションに current database が設定されていないとエラーになる。

CALL EXECUTE_AI_EVALUATION(
  'START',
  OBJECT_CONSTRUCT('run_name', 'indeed-eval-run-1'),
  '@INDEED_DEMO_DB.INDEED.EVALUATION_CONFIG/agent_evaluation_config.yaml'
);

-- ============================================================
-- Step 5: ステータス確認
-- ============================================================
CALL EXECUTE_AI_EVALUATION(
  'STATUS',
  OBJECT_CONSTRUCT('run_name', 'indeed-eval-run-1'),
  '@INDEED_DEMO_DB.INDEED.EVALUATION_CONFIG/agent_evaluation_config.yaml'
);

-- ============================================================
-- Step 6: 結果取得
-- ============================================================
SELECT
  INPUT,
  METRIC_NAME,
  EVAL_AGG_SCORE,
  METRIC_STATUS,
  DURATION_MS
FROM TABLE(SNOWFLAKE.LOCAL.GET_AI_EVALUATION_DATA(
  'INDEED_DEMO_DB',
  'INDEED',
  'INDEED_ANALYTICS_AGENT',
  'CORTEX AGENT',
  'indeed-eval-run-1')
)
ORDER BY INPUT, METRIC_NAME;

-- ============================================================
-- Step 7: エラー・警告ログ確認
-- ============================================================
SELECT * FROM TABLE(SNOWFLAKE.LOCAL.GET_AI_OBSERVABILITY_LOGS(
  'INDEED_DEMO_DB',
  'INDEED',
  'INDEED_ANALYTICS_AGENT',
  'CORTEX AGENT')
)
WHERE TRUE
  AND (record:"severity_text"='ERROR' OR record:"severity_text"='WARN')
  AND record_attributes:"snow.ai.observability.run.name"='indeed-eval-run-1';
