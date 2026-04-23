-- ============================================================
-- Indeed Japan Demo: Semantic View 作成
-- YAML → SYSTEM$CREATE_SEMANTIC_VIEW_FROM_YAML で作成
-- ============================================================
-- 注意: Semantic View は DDL (CREATE SEMANTIC VIEW) では直接作成できません。
-- SYSTEM$CORTEX_ANALYST_FAST_GENERATION で YAML を自動生成し、
-- SYSTEM$CREATE_SEMANTIC_VIEW_FROM_YAML で作成します。

USE DATABASE INDEED_DEMO_DB;
USE SCHEMA INDEED;

-- ============================================================
-- Step 1: FastGen で YAML 自動生成（オプション）
-- ============================================================
-- 以下は YAML のベースを自動生成する例です。
-- 生成された YAML を config/indeed_analytics_sv.yaml として手動で拡張しています。

/*
SELECT SYSTEM$CORTEX_ANALYST_FAST_GENERATION(
    $$
    {
        "tables": [
            {"table_name": "INDEED_DEMO_DB.INDEED.\"企業クライアント\""},
            {"table_name": "INDEED_DEMO_DB.INDEED.\"職種カテゴリ\""},
            {"table_name": "INDEED_DEMO_DB.INDEED.\"勤務地域\""},
            {"table_name": "INDEED_DEMO_DB.INDEED.\"求人掲載\""},
            {"table_name": "INDEED_DEMO_DB.INDEED.\"求人パフォーマンス日次\""},
            {"table_name": "INDEED_DEMO_DB.INDEED.\"応募者選考\""}
        ],
        "queries": [
            "SELECT c.\"業種\", SUM(p.\"広告費用\") FROM \"企業クライアント\" c JOIN \"求人掲載\" j ON c.\"企業ID\"=j.\"企業ID\" JOIN \"求人パフォーマンス日次\" p ON j.\"求人ID\"=p.\"求人ID\" GROUP BY c.\"業種\"",
            "SELECT \"選考ステータス\", COUNT(*) FROM \"応募者選考\" GROUP BY \"選考ステータス\""
        ],
        "semantic_model_name": "INDEED_ANALYTICS_SV"
    }
    $$
);
*/

-- ============================================================
-- Step 2: YAML を検証 (verify=TRUE)
-- ============================================================
-- config/indeed_analytics_sv.yaml の内容を使います。
-- ステージにYAMLをアップロードしてから実行するか、
-- $$ デリミタで直接 YAML を埋め込みます。

-- 検証のみ（ドライラン）
/*
SELECT SYSTEM$CREATE_SEMANTIC_VIEW_FROM_YAML(
    'INDEED_DEMO_DB.INDEED.INDEED_ANALYTICS_SV',
    $$
    <config/indeed_analytics_sv.yaml の内容をここに貼り付け>
    $$,
    TRUE  -- verify=TRUE: 検証のみ、作成しない
);
*/

-- ============================================================
-- Step 3: Semantic View 作成 (verify=FALSE)
-- ============================================================
-- 検証が通ったら verify=FALSE で実行して作成します。

SELECT SYSTEM$CREATE_SEMANTIC_VIEW_FROM_YAML(
    'INDEED_DEMO_DB.INDEED.INDEED_ANALYTICS_SV',
    $$
name: INDEED_ANALYTICS_SV
description: >-
  Indeed Japan の求人広告管理・採用パイプライン・営業収益分析のためのセマンティックモデル。
  企業クライアントの求人掲載、広告パフォーマンス（インプレッション、クリック、応募、CPA）、
  応募者の選考プロセスを分析できます。
tables:
  - name: QIYEKURAIANTO
    base_table:
      database: INDEED_DEMO_DB
      schema: INDEED
      table: '"企業クライアント"'
    description: Indeed に求人を掲載する企業クライアントのマスタテーブル
    synonyms: [企業, クライアント, 顧客, 広告主]
    primary_key:
      columns: [QIYEID]
    dimensions:
      - name: QIYEID
        expr: '"企業ID"'
        data_type: NUMBER
        description: 企業を一意に識別するID
        synonyms: [企業ID, クライアントID]
      - name: QIYEMING
        expr: '"企業名"'
        data_type: VARCHAR
        description: 企業の正式名称
        synonyms: [企業名, 会社名]
      - name: YEZHONG
        expr: '"業種"'
        data_type: VARCHAR
        description: 企業の業種分類
        synonyms: [業種, 業界]
        sample_values: [IT・通信, 製造業, サービス業, 小売・流通, 金融・保険]
      - name: CONGYEYUANGUIMO
        expr: '"従業員規模"'
        data_type: VARCHAR
        description: 従業員数による規模分類
        synonyms: [従業員規模, 企業規模]
        sample_values: [1-50名, 51-200名, 201-1000名, 1001-5000名, 5001名以上]
      - name: SUOZAIDE
        expr: '"所在地"'
        data_type: VARCHAR
        description: 企業の本社所在地
        synonyms: [所在地, 本社所在地]
      - name: QIYUEPURAN
        expr: '"契約プラン"'
        data_type: VARCHAR
        description: Indeedとの広告契約プラン
        synonyms: [契約プラン, プラン]
        sample_values: [スタンダード, プレミアム, エンタープライズ]
      - name: YUEEYUSUAN
        expr: '"月額予算"'
        data_type: NUMBER
        description: 月額広告予算（円）
        synonyms: [月額予算, 予算]
      - name: YINGYEDANDANGZHE
        expr: '"営業担当者"'
        data_type: VARCHAR
        description: 担当営業の氏名
        synonyms: [営業担当者, 担当者]
    time_dimensions:
      - name: QIYUEKAISHIRI
        expr: '"契約開始日"'
        data_type: DATE
        description: 契約開始日
        synonyms: [契約開始日]

  - name: ZHIZHONGKATEGORI
    base_table:
      database: INDEED_DEMO_DB
      schema: INDEED
      table: '"職種カテゴリ"'
    description: 求人の職種を大分類・中分類で管理するマスタ
    synonyms: [職種, カテゴリ]
    primary_key:
      columns: [ZHIZHONGKATEGORIID]
    dimensions:
      - name: ZHIZHONGKATEGORIID
        expr: '"職種カテゴリID"'
        data_type: NUMBER
        description: 職種カテゴリID
      - name: DAFENLEI
        expr: '"大分類"'
        data_type: VARCHAR
        description: 職種の大分類
        synonyms: [大分類]
        sample_values: [IT・エンジニア, 営業, 事務・管理, マーケティング]
      - name: ZHONGFENLEI
        expr: '"中分類"'
        data_type: VARCHAR
        description: 職種の中分類
        synonyms: [中分類]

  - name: QINWUDEYU
    base_table:
      database: INDEED_DEMO_DB
      schema: INDEED
      table: '"勤務地域"'
    description: 勤務地の都道府県・地方情報（全47都道府県）
    synonyms: [勤務地, 地域, エリア]
    primary_key:
      columns: [DEYUID]
    dimensions:
      - name: DEYUID
        expr: '"地域ID"'
        data_type: NUMBER
        description: 地域ID
      - name: DOUDAOFUXIAN
        expr: '"都道府県"'
        data_type: VARCHAR
        description: 都道府県名
        synonyms: [都道府県, 県]
        sample_values: [東京都, 大阪府, 愛知県, 福岡県, 北海道]
      - name: DEFANG
        expr: '"地方"'
        data_type: VARCHAR
        description: 地方区分
        synonyms: [地方]
        sample_values: [関東, 近畿, 中部, 九州, 東北]
      - name: ZHUYAODOUSHIFURAGU
        expr: '"主要都市フラグ"'
        data_type: BOOLEAN
        description: 主要都市かどうか
        synonyms: [主要都市フラグ]

  - name: QIURENJIEZAI
    base_table:
      database: INDEED_DEMO_DB
      schema: INDEED
      table: '"求人掲載"'
    description: Indeed上の求人掲載情報
    synonyms: [求人, 求人掲載, 案件]
    primary_key:
      columns: [QIURENID]
    dimensions:
      - name: QIURENID
        expr: '"求人ID"'
        data_type: NUMBER
        description: 求人ID
      - name: QIYEID
        expr: '"企業ID"'
        data_type: NUMBER
        description: 掲載企業のID
      - name: QIURENTAITORU
        expr: '"求人タイトル"'
        data_type: VARCHAR
        description: 求人タイトル
        synonyms: [求人タイトル, タイトル]
      - name: ZHIZHONGKATEGORIID
        expr: '"職種カテゴリID"'
        data_type: NUMBER
        description: 職種カテゴリID
      - name: QINWUDEYUID
        expr: '"勤務地域ID"'
        data_type: NUMBER
        description: 勤務地域ID
      - name: GUYONGXINGTAI
        expr: '"雇用形態"'
        data_type: VARCHAR
        description: 雇用形態
        synonyms: [雇用形態]
        sample_values: [正社員, 契約社員, 派遣社員, パート・アルバイト, 業務委託]
      - name: JIEZAISUTETASU
        expr: '"掲載ステータス"'
        data_type: VARCHAR
        description: 掲載ステータス
        sample_values: [掲載中, 終了, 下書き]
      - name: SUPONSADOQIURENFURAGU
        expr: '"スポンサード求人フラグ"'
        data_type: BOOLEAN
        description: スポンサード求人かどうか
        synonyms: [スポンサード]
    facts:
      - name: NIANSHOUXIAXIAN
        expr: '"年収下限"'
        data_type: NUMBER
        description: 年収下限（万円）
        synonyms: [年収下限]
      - name: NIANSHOUSHANGXIAN
        expr: '"年収上限"'
        data_type: NUMBER
        description: 年収上限（万円）
        synonyms: [年収上限]
      - name: CPCDANSI
        expr: '"CPC単価"'
        data_type: NUMBER
        description: クリック単価（円）
        synonyms: [CPC単価, CPC]
    time_dimensions:
      - name: JIEZAIKAISHIRI
        expr: '"掲載開始日"'
        data_type: DATE
        description: 掲載開始日
        synonyms: [掲載開始日]
      - name: JIEZAIZHONGLERI
        expr: '"掲載終了日"'
        data_type: DATE
        description: 掲載終了日

  - name: QIURENPAFUOMANSURICI
    base_table:
      database: INDEED_DEMO_DB
      schema: INDEED
      table: '"求人パフォーマンス日次"'
    description: 求人広告の日次パフォーマンスデータ
    synonyms: [パフォーマンス, 広告パフォーマンス, KPI]
    dimensions:
      - name: PAFUOMANSUID
        expr: '"パフォーマンスID"'
        data_type: NUMBER
        description: パフォーマンスID
      - name: QIURENID
        expr: '"求人ID"'
        data_type: NUMBER
        description: 求人ID
    time_dimensions:
      - name: RIFU
        expr: '"日付"'
        data_type: DATE
        description: 計測日
        synonyms: [日付]
    facts:
      - name: INPURETSHIYONSHU
        expr: '"インプレッション数"'
        data_type: NUMBER
        description: 表示回数
        synonyms: [インプレッション数]
      - name: KURITKUSHU
        expr: '"クリック数"'
        data_type: NUMBER
        description: クリック回数
        synonyms: [クリック数]
      - name: YINGMUSHU
        expr: '"応募数"'
        data_type: NUMBER
        description: 応募件数
        synonyms: [応募数]
      - name: GUANGGAOFEIYONG
        expr: '"広告費用"'
        data_type: NUMBER
        description: 広告費用（円）
        synonyms: [広告費用, 広告費]
      - name: CTR
        expr: CTR
        data_type: FLOAT
        description: クリック率
        synonyms: [CTR, クリック率]
      - name: YINGMULU
        expr: '"応募率"'
        data_type: FLOAT
        description: 応募率
        synonyms: [応募率]
      - name: CPA
        expr: CPA
        data_type: NUMBER
        description: 応募単価（円）
        synonyms: [CPA, 応募単価]
    metrics:
      - name: TOTAL_AD_SPEND
        expr: SUM("広告費用")
        description: 広告費合計
        synonyms: [総広告費, 広告費合計]
      - name: TOTAL_CLICKS
        expr: SUM("クリック数")
        description: クリック数合計
        synonyms: [総クリック数]
      - name: TOTAL_APPLICATIONS
        expr: SUM("応募数")
        description: 応募数合計
        synonyms: [総応募数]

  - name: YINGMUZHEXUANKAO
    base_table:
      database: INDEED_DEMO_DB
      schema: INDEED
      table: '"応募者選考"'
    description: 応募者の選考プロセス管理テーブル
    synonyms: [応募者, 選考, 採用パイプライン]
    dimensions:
      - name: XUANKAOID
        expr: '"選考ID"'
        data_type: NUMBER
        description: 選考ID
      - name: QIURENID
        expr: '"求人ID"'
        data_type: NUMBER
        description: 求人ID
      - name: YINGMUZHENIANLINGCENG
        expr: '"応募者年齢層"'
        data_type: VARCHAR
        description: 応募者の年齢層
        synonyms: [年齢層]
        sample_values: [20代前半, 20代後半, 30代前半, 40代前半, 50代以上]
      - name: YINGMUZHEXINGBIE
        expr: '"応募者性別"'
        data_type: VARCHAR
        description: 応募者の性別
        synonyms: [性別]
      - name: XUANKAOSUTETASU
        expr: '"選考ステータス"'
        data_type: VARCHAR
        description: 選考ステータス
        synonyms: [選考ステータス, ステータス]
        sample_values: [書類通過, 一次面接, 二次面接, 最終面接, 内定, 入社, 不合格, 辞退]
    time_dimensions:
      - name: YINGMURI
        expr: '"応募日"'
        data_type: DATE
        description: 応募日
      - name: SUTETASUGENGXINRI
        expr: '"ステータス更新日"'
        data_type: DATE
        description: ステータス更新日
      - name: NEIDINGRI
        expr: '"内定日"'
        data_type: DATE
        description: 内定日
      - name: RUSHERI
        expr: '"入社日"'
        data_type: DATE
        description: 入社日
    metrics:
      - name: TOTAL_APPLICANTS
        expr: COUNT("選考ID")
        description: 応募者数合計
        synonyms: [応募者数]
      - name: HIRE_COUNT
        expr: COUNT_IF("選考ステータス" = '入社')
        description: 入社者数
        synonyms: [入社数, 採用数]

relationships:
  - name: QIURENJIEZAI_TO_QIYEKURAIANTO
    left_table: QIURENJIEZAI
    right_table: QIYEKURAIANTO
    join_type: inner
    relationship_type: many_to_one
    relationship_columns:
      - left_column: QIYEID
        right_column: QIYEID
  - name: QIURENJIEZAI_TO_ZHIZHONGKATEGORI
    left_table: QIURENJIEZAI
    right_table: ZHIZHONGKATEGORI
    join_type: inner
    relationship_type: many_to_one
    relationship_columns:
      - left_column: ZHIZHONGKATEGORIID
        right_column: ZHIZHONGKATEGORIID
  - name: QIURENJIEZAI_TO_QINWUDEYU
    left_table: QIURENJIEZAI
    right_table: QINWUDEYU
    join_type: inner
    relationship_type: many_to_one
    relationship_columns:
      - left_column: QINWUDEYUID
        right_column: DEYUID
  - name: QIURENPAFUOMANSURICI_TO_QIURENJIEZAI
    left_table: QIURENPAFUOMANSURICI
    right_table: QIURENJIEZAI
    join_type: inner
    relationship_type: many_to_one
    relationship_columns:
      - left_column: QIURENID
        right_column: QIURENID
  - name: YINGMUZHEXUANKAO_TO_QIURENJIEZAI
    left_table: YINGMUZHEXUANKAO
    right_table: QIURENJIEZAI
    join_type: inner
    relationship_type: many_to_one
    relationship_columns:
      - left_column: QIURENID
        right_column: QIURENID

verified_queries:
  - name: industry_performance
    question: 業種別の求人数、広告費、クリック数、応募数を教えて
    sql: >-
      SELECT t1."業種", COUNT(DISTINCT t2."求人ID") AS "求人数",
        SUM(t3."広告費用") AS "総広告費", SUM(t3."クリック数") AS "総クリック数",
        SUM(t3."応募数") AS "総応募数"
      FROM INDEED_DEMO_DB.INDEED."企業クライアント" t1
      JOIN INDEED_DEMO_DB.INDEED."求人掲載" t2 ON t1."企業ID" = t2."企業ID"
      JOIN INDEED_DEMO_DB.INDEED."求人パフォーマンス日次" t3 ON t2."求人ID" = t3."求人ID"
      GROUP BY t1."業種" ORDER BY "総広告費" DESC
    verified_at: 1713830400
    verified_by: system
  - name: prefecture_applications
    question: 都道府県別の求人数と応募数は？
    sql: >-
      SELECT t1."都道府県", t1."地方", COUNT(DISTINCT t2."求人ID") AS "求人数",
        SUM(t3."応募数") AS "応募数"
      FROM INDEED_DEMO_DB.INDEED."勤務地域" t1
      JOIN INDEED_DEMO_DB.INDEED."求人掲載" t2 ON t1."地域ID" = t2."勤務地域ID"
      JOIN INDEED_DEMO_DB.INDEED."求人パフォーマンス日次" t3 ON t2."求人ID" = t3."求人ID"
      GROUP BY t1."都道府県", t1."地方" ORDER BY "応募数" DESC
    verified_at: 1713830400
    verified_by: system
  - name: selection_status_count
    question: 選考ステータス別の応募者数を見せて
    sql: >-
      SELECT "選考ステータス", COUNT(*) AS "件数"
      FROM INDEED_DEMO_DB.INDEED."応募者選考"
      GROUP BY "選考ステータス" ORDER BY "件数" DESC
    verified_at: 1713830400
    verified_by: system
  - name: monthly_ad_performance
    question: 月別の広告費用、クリック数、応募数、CPAの推移は？
    sql: >-
      SELECT DATE_TRUNC('month', "日付") AS "月",
        SUM("広告費用") AS "月次広告費", SUM("クリック数") AS "月次クリック数",
        SUM("応募数") AS "月次応募数",
        CASE WHEN SUM("応募数") > 0 THEN ROUND(SUM("広告費用")/SUM("応募数")) ELSE NULL END AS "月次CPA"
      FROM INDEED_DEMO_DB.INDEED."求人パフォーマンス日次"
      GROUP BY "月" ORDER BY "月"
    verified_at: 1713830400
    verified_by: system
  - name: top_companies_by_spend
    question: 広告費が多い企業トップ20とそのCPAは？
    sql: >-
      SELECT t1."企業名", t1."契約プラン", SUM(t3."広告費用") AS "広告費合計",
        SUM(t3."応募数") AS "応募数合計",
        CASE WHEN SUM(t3."応募数") > 0 THEN ROUND(SUM(t3."広告費用")/SUM(t3."応募数")) ELSE NULL END AS "CPA"
      FROM INDEED_DEMO_DB.INDEED."企業クライアント" t1
      JOIN INDEED_DEMO_DB.INDEED."求人掲載" t2 ON t1."企業ID" = t2."企業ID"
      JOIN INDEED_DEMO_DB.INDEED."求人パフォーマンス日次" t3 ON t2."求人ID" = t3."求人ID"
      GROUP BY t1."企業名", t1."契約プラン" ORDER BY "広告費合計" DESC LIMIT 20
    verified_at: 1713830400
    verified_by: system
    $$,
    FALSE  -- verify=FALSE: 実際に作成
);
