-- ============================================================
-- Indeed Japan Demo: Cortex Search Service 作成
-- PDFドキュメントをパースしてCortex Search Serviceを構築
-- ============================================================

USE DATABASE INDEED_DEMO_DB;
USE SCHEMA INDEED;

-- ============================================================
-- 1. ドキュメント格納用ステージ作成
-- ============================================================
-- 技術ポイント:
-- PARSE_DOCUMENT はクライアント側暗号化(SNOWFLAKE_FULL)をサポートしない。
-- ENCRYPTION = (TYPE = 'SNOWFLAKE_SSE') でサーバー側暗号化を指定する必要がある。
-- DIRECTORY = (ENABLE = TRUE) でディレクトリテーブルを有効化。

CREATE OR REPLACE STAGE INDEED_DEMO_DB.INDEED.DOCUMENTS
  DIRECTORY = (ENABLE = TRUE)
  ENCRYPTION = (TYPE = 'SNOWFLAKE_SSE')
  COMMENT = 'Indeed Japan関連ドキュメント格納用ステージ';

-- ============================================================
-- 2. PDFアップロード（ローカル実行時）
-- ============================================================
-- 以下のPUTコマンドはローカル環境から実行してください。
-- docs/ ディレクトリ内の5つのPDFをアップロードします。
--
-- PUT 'file:///path/to/docs/indeed_ad_operation_guide.pdf' @DOCUMENTS AUTO_COMPRESS=FALSE OVERWRITE=TRUE;
-- PUT 'file:///path/to/docs/indeed_faq.pdf' @DOCUMENTS AUTO_COMPRESS=FALSE OVERWRITE=TRUE;
-- PUT 'file:///path/to/docs/indeed_job_posting_guide.pdf' @DOCUMENTS AUTO_COMPRESS=FALSE OVERWRITE=TRUE;
-- PUT 'file:///path/to/docs/indeed_pricing_plans.pdf' @DOCUMENTS AUTO_COMPRESS=FALSE OVERWRITE=TRUE;
-- PUT 'file:///path/to/docs/indeed_success_stories.pdf' @DOCUMENTS AUTO_COMPRESS=FALSE OVERWRITE=TRUE;

-- アップロード確認
LIST @DOCUMENTS;

-- ============================================================
-- 3. ドキュメントテーブル作成
-- ============================================================
CREATE OR REPLACE TABLE INDEED_DEMO_DB.INDEED.INDEED_DOCUMENTS (
    DOC_ID VARCHAR,
    FILE_NAME VARCHAR,
    CHUNK_ID INT,
    CHUNK_TEXT VARCHAR,
    DOCUMENT_TITLE VARCHAR,
    DOCUMENT_CATEGORY VARCHAR
);

-- ============================================================
-- 4. PDFパース & チャンク分割 & テーブル格納
-- ============================================================
-- 技術ポイント:
-- SNOWFLAKE.CORTEX.PARSE_DOCUMENT でPDFからテキストを抽出。
-- mode='LAYOUT' でレイアウト情報を保持した抽出を行う。
-- SPLIT_TO_TABLE で段落単位にチャンク分割し、
-- Cortex Search の検索精度を向上させる。

INSERT INTO INDEED_DEMO_DB.INDEED.INDEED_DOCUMENTS
    (DOC_ID, FILE_NAME, CHUNK_ID, CHUNK_TEXT, DOCUMENT_TITLE, DOCUMENT_CATEGORY)
WITH parsed_docs AS (
    SELECT 
        'doc_01' AS doc_id,
        'indeed_ad_operation_guide.pdf' AS file_name,
        'Indeed 広告運用ガイド' AS document_title,
        '広告運用' AS document_category,
        SNOWFLAKE.CORTEX.PARSE_DOCUMENT(
            @INDEED_DEMO_DB.INDEED.DOCUMENTS,
            'indeed_ad_operation_guide.pdf',
            {'mode': 'LAYOUT'}
        ):content::VARCHAR AS content
    UNION ALL
    SELECT 
        'doc_02', 'indeed_pricing_plans.pdf',
        'Indeed 料金プランガイド', '料金プラン',
        SNOWFLAKE.CORTEX.PARSE_DOCUMENT(
            @INDEED_DEMO_DB.INDEED.DOCUMENTS,
            'indeed_pricing_plans.pdf',
            {'mode': 'LAYOUT'}
        ):content::VARCHAR
    UNION ALL
    SELECT 
        'doc_03', 'indeed_success_stories.pdf',
        'Indeed 導入事例集', '導入事例',
        SNOWFLAKE.CORTEX.PARSE_DOCUMENT(
            @INDEED_DEMO_DB.INDEED.DOCUMENTS,
            'indeed_success_stories.pdf',
            {'mode': 'LAYOUT'}
        ):content::VARCHAR
    UNION ALL
    SELECT 
        'doc_04', 'indeed_job_posting_guide.pdf',
        'Indeed 求人掲載ガイド', '求人掲載',
        SNOWFLAKE.CORTEX.PARSE_DOCUMENT(
            @INDEED_DEMO_DB.INDEED.DOCUMENTS,
            'indeed_job_posting_guide.pdf',
            {'mode': 'LAYOUT'}
        ):content::VARCHAR
    UNION ALL
    SELECT 
        'doc_05', 'indeed_faq.pdf',
        'Indeed よくある質問集', 'FAQ',
        SNOWFLAKE.CORTEX.PARSE_DOCUMENT(
            @INDEED_DEMO_DB.INDEED.DOCUMENTS,
            'indeed_faq.pdf',
            {'mode': 'LAYOUT'}
        ):content::VARCHAR
),
chunked AS (
    SELECT 
        doc_id, file_name, document_title, document_category,
        s.INDEX AS chunk_id,
        TRIM(s.VALUE::VARCHAR) AS chunk_text
    FROM parsed_docs,
        LATERAL SPLIT_TO_TABLE(content, '\n\n') s
    WHERE TRIM(s.VALUE::VARCHAR) <> ''
)
SELECT doc_id, file_name, chunk_id, chunk_text, document_title, document_category
FROM chunked;

-- 格納確認
SELECT DOCUMENT_TITLE, DOCUMENT_CATEGORY, COUNT(*) AS chunk_count
FROM INDEED_DEMO_DB.INDEED.INDEED_DOCUMENTS
GROUP BY DOCUMENT_TITLE, DOCUMENT_CATEGORY
ORDER BY MIN(DOC_ID);

-- ============================================================
-- 5. Cortex Search Service 作成
-- ============================================================
-- 技術ポイント:
-- ON: 検索対象のテキストカラムを指定
-- ATTRIBUTES: フィルタリング・ファセットに使用するカラム
-- TARGET_LAG: データ更新の遅延許容（ここでは1時間）
-- 埋め込みモデルは自動で snowflake-arctic-embed-m-v1.5 が使用される

CREATE OR REPLACE CORTEX SEARCH SERVICE INDEED_DEMO_DB.INDEED.INDEED_DOCUMENT_SEARCH
  ON CHUNK_TEXT
  ATTRIBUTES DOCUMENT_TITLE, DOCUMENT_CATEGORY
  WAREHOUSE = COMPUTE_WH
  TARGET_LAG = '1 hour'
  COMMENT = 'Indeed Japan関連ドキュメント検索サービス'
  AS (
    SELECT 
        CHUNK_TEXT,
        DOCUMENT_TITLE,
        DOCUMENT_CATEGORY,
        DOC_ID,
        FILE_NAME
    FROM INDEED_DEMO_DB.INDEED.INDEED_DOCUMENTS
  );

-- 確認
SHOW CORTEX SEARCH SERVICES IN SCHEMA INDEED_DEMO_DB.INDEED;
