-- ============================================================
-- Indeed Japan Demo: テーブル作成DDL
-- Snowflake Intelligence デモ用スタースキーマ
-- ============================================================

-- データベース & スキーマ作成
CREATE DATABASE IF NOT EXISTS INDEED_DEMO_DB;
CREATE SCHEMA IF NOT EXISTS INDEED_DEMO_DB.INDEED;

USE DATABASE INDEED_DEMO_DB;
USE SCHEMA INDEED;

-- ============================================================
-- ディメンションテーブル
-- ============================================================

-- 企業クライアント（500社）
CREATE OR REPLACE TABLE "企業クライアント" (
    "企業ID"       NUMBER(38,0) NOT NULL,
    "企業名"       VARCHAR(100) NOT NULL,
    "業種"         VARCHAR(50) NOT NULL,
    "従業員規模"   VARCHAR(20) NOT NULL,
    "所在地"       VARCHAR(10) NOT NULL,
    "契約プラン"   VARCHAR(20) NOT NULL,
    "契約開始日"   DATE NOT NULL,
    "月額予算"     NUMBER(38,0) NOT NULL,
    "営業担当者"   VARCHAR(30) NOT NULL,
    PRIMARY KEY ("企業ID")
);

-- 職種カテゴリ（32件）
CREATE OR REPLACE TABLE "職種カテゴリ" (
    "職種カテゴリID" NUMBER(38,0) NOT NULL,
    "大分類"         VARCHAR(50) NOT NULL,
    "中分類"         VARCHAR(50) NOT NULL,
    PRIMARY KEY ("職種カテゴリID")
);

-- 勤務地域（47都道府県）
CREATE OR REPLACE TABLE "勤務地域" (
    "地域ID"         NUMBER(38,0) NOT NULL,
    "都道府県"       VARCHAR(10) NOT NULL,
    "地方"           VARCHAR(10) NOT NULL,
    "主要都市フラグ" BOOLEAN DEFAULT FALSE,
    PRIMARY KEY ("地域ID")
);

-- ============================================================
-- ブリッジテーブル（求人掲載）
-- ============================================================

-- 求人掲載（5,123件）
CREATE OR REPLACE TABLE "求人掲載" (
    "求人ID"               NUMBER(38,0) NOT NULL,
    "企業ID"               NUMBER(38,0) NOT NULL,
    "求人タイトル"         VARCHAR(200) NOT NULL,
    "職種カテゴリID"       NUMBER(38,0) NOT NULL,
    "勤務地域ID"           NUMBER(38,0) NOT NULL,
    "雇用形態"             VARCHAR(20) NOT NULL,
    "年収下限"             NUMBER(38,0),
    "年収上限"             NUMBER(38,0),
    "掲載開始日"           DATE NOT NULL,
    "掲載終了日"           DATE,
    "掲載ステータス"       VARCHAR(10) NOT NULL,
    "CPC単価"              NUMBER(38,0) NOT NULL,
    "スポンサード求人フラグ" BOOLEAN DEFAULT FALSE,
    PRIMARY KEY ("求人ID")
);

-- ============================================================
-- ファクトテーブル
-- ============================================================

-- 求人パフォーマンス日次（10,800件）
CREATE OR REPLACE TABLE "求人パフォーマンス日次" (
    "パフォーマンスID" NUMBER(18,0),
    "求人ID"           NUMBER(38,0),
    "日付"             DATE,
    "インプレッション数" NUMBER(20,0),
    "クリック数"       NUMBER(38,0),
    "応募数"           NUMBER(38,0),
    "広告費用"         NUMBER(38,0),
    CTR                FLOAT,
    "応募率"           FLOAT,
    CPA                NUMBER(38,0)
);

-- 応募者選考（8,000件）
CREATE OR REPLACE TABLE "応募者選考" (
    "選考ID"           NUMBER(18,0),
    "求人ID"           NUMBER(20,0),
    "応募日"           DATE,
    "応募者年齢層"     VARCHAR(16777216),
    "応募者性別"       VARCHAR(16777216),
    "選考ステータス"   VARCHAR(4),
    "ステータス更新日" DATE,
    "内定日"           DATE,
    "入社日"           DATE
);
