-- ============================================================
-- Indeed Japan Demo: ダミーデータ生成
-- Snowflake の GENERATOR + RANDOM 関数でデータ生成
-- ============================================================

USE DATABASE INDEED_DEMO_DB;
USE SCHEMA INDEED;

-- ============================================================
-- 1. 職種カテゴリ（32件）
-- ============================================================
INSERT INTO "職種カテゴリ" ("職種カテゴリID", "大分類", "中分類")
SELECT
    ROW_NUMBER() OVER (ORDER BY d.val, s.val),
    d.val,
    s.val
FROM (
    SELECT column1 AS val FROM VALUES
        ('IT・エンジニア'),('営業'),('事務・管理'),('マーケティング'),
        ('販売・サービス'),('医療・福祉'),('製造・技術'),('クリエイティブ')
) d
CROSS JOIN (
    SELECT column1 AS val FROM VALUES
        ('マネージャー'),('スペシャリスト'),('アシスタント'),('コンサルタント')
) s;

-- ============================================================
-- 2. 勤務地域（47都道府県）
-- ============================================================
INSERT INTO "勤務地域" ("地域ID", "都道府県", "地方", "主要都市フラグ")
SELECT column1, column2, column3, column4 FROM VALUES
    (1,'北海道','北海道',TRUE),(2,'青森県','東北',FALSE),(3,'岩手県','東北',FALSE),
    (4,'宮城県','東北',TRUE),(5,'秋田県','東北',FALSE),(6,'山形県','東北',FALSE),
    (7,'福島県','東北',FALSE),(8,'茨城県','関東',FALSE),(9,'栃木県','関東',FALSE),
    (10,'群馬県','関東',FALSE),(11,'埼玉県','関東',TRUE),(12,'千葉県','関東',TRUE),
    (13,'東京都','関東',TRUE),(14,'神奈川県','関東',TRUE),(15,'新潟県','中部',FALSE),
    (16,'富山県','中部',FALSE),(17,'石川県','中部',FALSE),(18,'福井県','中部',FALSE),
    (19,'山梨県','中部',FALSE),(20,'長野県','中部',FALSE),(21,'岐阜県','中部',FALSE),
    (22,'静岡県','中部',FALSE),(23,'愛知県','中部',TRUE),(24,'三重県','近畿',FALSE),
    (25,'滋賀県','近畿',FALSE),(26,'京都府','近畿',TRUE),(27,'大阪府','近畿',TRUE),
    (28,'兵庫県','近畿',TRUE),(29,'奈良県','近畿',FALSE),(30,'和歌山県','近畿',FALSE),
    (31,'鳥取県','中国',FALSE),(32,'島根県','中国',FALSE),(33,'岡山県','中国',FALSE),
    (34,'広島県','中国',TRUE),(35,'山口県','中国',FALSE),(36,'徳島県','四国',FALSE),
    (37,'香川県','四国',FALSE),(38,'愛媛県','四国',FALSE),(39,'高知県','四国',FALSE),
    (40,'福岡県','九州',TRUE),(41,'佐賀県','九州',FALSE),(42,'長崎県','九州',FALSE),
    (43,'熊本県','九州',FALSE),(44,'大分県','九州',FALSE),(45,'宮崎県','九州',FALSE),
    (46,'鹿児島県','九州',FALSE),(47,'沖縄県','九州',FALSE);

-- ============================================================
-- 3. 企業クライアント（500社）
-- ============================================================
INSERT INTO "企業クライアント"
    ("企業ID", "企業名", "業種", "従業員規模", "所在地", "契約プラン", "契約開始日", "月額予算", "営業担当者")
SELECT
    SEQ4() + 1 AS "企業ID",
    -- ランダムな企業名を生成（接頭辞 + 接尾辞）
    ARRAY_CONSTRUCT(
        'フロンティア','イノベーション','サンライズ','スマート','リンク',
        'マルチ','グローバル','ネクスト','テック','メディカル',
        'ユナイテッド','クリエイト','アドバンス','プライム','エース'
    )[MOD(ABS(RANDOM()), 15)]::VARCHAR ||
    ARRAY_CONSTRUCT(
        'ワークス','カンパニー','ソリューションズ','プランニング','コーポレーション',
        'ネットワーク','エンタープライズ','ホールディングス','フーズ','クリニック',
        'テクノロジー','サービス','コミュニケーションズ','パートナーズ','グループ'
    )[MOD(ABS(RANDOM()), 15)]::VARCHAR AS "企業名",
    ARRAY_CONSTRUCT(
        'IT・通信','製造業','サービス業','小売・流通','金融・保険',
        '医療・福祉','建設・不動産','教育','飲食','コンサルティング',
        '広告・メディア','物流・運輸','エネルギー','人材','不動産'
    )[MOD(ABS(RANDOM()), 15)]::VARCHAR AS "業種",
    ARRAY_CONSTRUCT(
        '1-50名','51-200名','201-1000名','1001-5000名','5001名以上'
    )[MOD(ABS(RANDOM()), 5)]::VARCHAR AS "従業員規模",
    ARRAY_CONSTRUCT(
        '東京都','大阪府','愛知県','福岡県','北海道',
        '神奈川県','埼玉県','千葉県','京都府','兵庫県'
    )[MOD(ABS(RANDOM()), 10)]::VARCHAR AS "所在地",
    ARRAY_CONSTRUCT(
        'スタンダード','スタンダード','スタンダード','プレミアム','プレミアム','エンタープライズ'
    )[MOD(ABS(RANDOM()), 6)]::VARCHAR AS "契約プラン",
    DATEADD('day', -MOD(ABS(RANDOM()), 730), CURRENT_DATE()) AS "契約開始日",
    (MOD(ABS(RANDOM()), 50) + 5) * 10000 AS "月額予算",
    ARRAY_CONSTRUCT(
        '田中太郎','佐藤花子','鈴木一郎','高橋美咲','伊藤健太',
        '渡辺由美','山本翔太','中村あかり','小林大輔','加藤真理'
    )[MOD(ABS(RANDOM()), 10)]::VARCHAR AS "営業担当者"
FROM TABLE(GENERATOR(ROWCOUNT => 500));

-- ============================================================
-- 4. 求人掲載（約5,000件）
-- ============================================================
INSERT INTO "求人掲載"
    ("求人ID", "企業ID", "求人タイトル", "職種カテゴリID", "勤務地域ID",
     "雇用形態", "年収下限", "年収上限", "掲載開始日", "掲載終了日",
     "掲載ステータス", "CPC単価", "スポンサード求人フラグ")
SELECT
    SEQ4() + 1 AS "求人ID",
    MOD(ABS(RANDOM()), 500) + 1 AS "企業ID",
    ARRAY_CONSTRUCT(
        'Webエンジニア募集','法人営業','経理スタッフ','マーケティング担当',
        '店舗スタッフ','看護師','製造ラインリーダー','デザイナー',
        'データサイエンティスト','プロジェクトマネージャー','カスタマーサポート',
        '人事担当','物流管理','コンサルタント','営業アシスタント'
    )[MOD(ABS(RANDOM()), 15)]::VARCHAR ||
    ' - ' ||
    ARRAY_CONSTRUCT('正社員','未経験歓迎','リモートOK','急募','高待遇')[MOD(ABS(RANDOM()), 5)]::VARCHAR
    AS "求人タイトル",
    MOD(ABS(RANDOM()), 32) + 1 AS "職種カテゴリID",
    MOD(ABS(RANDOM()), 47) + 1 AS "勤務地域ID",
    ARRAY_CONSTRUCT('正社員','契約社員','派遣社員','パート・アルバイト','業務委託')[MOD(ABS(RANDOM()), 5)]::VARCHAR AS "雇用形態",
    (MOD(ABS(RANDOM()), 20) + 20) * 10 AS "年収下限",
    (MOD(ABS(RANDOM()), 30) + 30) * 10 AS "年収上限",
    DATEADD('day', -MOD(ABS(RANDOM()), 120), CURRENT_DATE()) AS "掲載開始日",
    CASE WHEN MOD(ABS(RANDOM()), 3) = 0
         THEN DATEADD('day', MOD(ABS(RANDOM()), 60), CURRENT_DATE())
         ELSE NULL END AS "掲載終了日",
    ARRAY_CONSTRUCT('掲載中','掲載中','掲載中','終了','下書き')[MOD(ABS(RANDOM()), 5)]::VARCHAR AS "掲載ステータス",
    MOD(ABS(RANDOM()), 200) + 50 AS "CPC単価",
    CASE WHEN MOD(ABS(RANDOM()), 4) = 0 THEN TRUE ELSE FALSE END AS "スポンサード求人フラグ"
FROM TABLE(GENERATOR(ROWCOUNT => 5123));

-- ============================================================
-- 5. 求人パフォーマンス日次（約10,000件）
-- ============================================================
INSERT INTO "求人パフォーマンス日次"
    ("パフォーマンスID", "求人ID", "日付", "インプレッション数", "クリック数",
     "応募数", "広告費用", CTR, "応募率", CPA)
SELECT
    SEQ4() + 1 AS "パフォーマンスID",
    MOD(ABS(RANDOM()), 5123) + 1 AS "求人ID",
    DATEADD('day', -MOD(ABS(RANDOM()), 120), CURRENT_DATE()) AS "日付",
    imp AS "インプレッション数",
    clicks AS "クリック数",
    apps AS "応募数",
    clicks * (MOD(ABS(RANDOM()), 150) + 50) AS "広告費用",
    ROUND(clicks / NULLIF(imp, 0), 4) AS CTR,
    ROUND(apps / NULLIF(clicks, 0), 4) AS "応募率",
    CASE WHEN apps > 0 THEN ROUND(clicks * (MOD(ABS(RANDOM()), 150) + 50) / apps) ELSE NULL END AS CPA
FROM (
    SELECT
        SEQ4() + 1 AS row_id,
        MOD(ABS(RANDOM()), 2000) + 100 AS imp,
        MOD(ABS(RANDOM()), 100) + 1 AS clicks,
        MOD(ABS(RANDOM()), 5) AS apps
    FROM TABLE(GENERATOR(ROWCOUNT => 10800))
);

-- ============================================================
-- 6. 応募者選考（8,000件）
-- ============================================================
INSERT INTO "応募者選考"
    ("選考ID", "求人ID", "応募日", "応募者年齢層", "応募者性別",
     "選考ステータス", "ステータス更新日", "内定日", "入社日")
SELECT
    SEQ4() + 1 AS "選考ID",
    MOD(ABS(RANDOM()), 5123) + 1 AS "求人ID",
    DATEADD('day', -MOD(ABS(RANDOM()), 120), CURRENT_DATE()) AS "応募日",
    ARRAY_CONSTRUCT(
        '20代前半','20代後半','30代前半','30代後半','40代前半','40代後半','50代以上'
    )[MOD(ABS(RANDOM()), 7)]::VARCHAR AS "応募者年齢層",
    ARRAY_CONSTRUCT('男性','女性','その他')[MOD(ABS(RANDOM()), 3)]::VARCHAR AS "応募者性別",
    status AS "選考ステータス",
    DATEADD('day', MOD(ABS(RANDOM()), 30),
            DATEADD('day', -MOD(ABS(RANDOM()), 120), CURRENT_DATE())) AS "ステータス更新日",
    CASE WHEN status IN ('内定','入社')
         THEN DATEADD('day', MOD(ABS(RANDOM()), 30),
                       DATEADD('day', -MOD(ABS(RANDOM()), 60), CURRENT_DATE()))
         ELSE NULL END AS "内定日",
    CASE WHEN status = '入社'
         THEN DATEADD('day', MOD(ABS(RANDOM()), 30), CURRENT_DATE())
         ELSE NULL END AS "入社日"
FROM (
    SELECT
        SEQ4() + 1,
        ARRAY_CONSTRUCT(
            '書類通過','一次面接','二次面接','最終面接','内定','入社','不合格','不合格','不合格','辞退'
        )[MOD(ABS(RANDOM()), 10)]::VARCHAR AS status
    FROM TABLE(GENERATOR(ROWCOUNT => 8000))
);
