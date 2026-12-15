-- リリース前の DB（スキーマ版数 13）を作る。初回起動時に postgres ユーザーで1回だけ流す。
CREATE DATABASE orderdb;
\c orderdb

CREATE TABLE schema_version (
  version     integer      PRIMARY KEY,
  description text         NOT NULL,
  applied_at  timestamp    NOT NULL DEFAULT now()
);
INSERT INTO schema_version (version, description, applied_at) VALUES
  (12, 'v1.2.0', '2026-06-01 22:00'),
  (13, 'v1.3.0', '2026-10-01 22:00');

CREATE TABLE m_status (
  status_code varchar(2)  PRIMARY KEY,
  status_name varchar(20) NOT NULL
);
INSERT INTO m_status VALUES ('10','受付'),('20','出荷準備'),('30','出荷済'),('90','キャンセル');

CREATE TABLE orders (
  order_id    integer     PRIMARY KEY,
  order_date  date        NOT NULL,
  item_type   varchar(10) NOT NULL,   -- FOOD（軽減税率8%）／ GOODS（10%）
  amount      integer     NOT NULL,
  tax_rate    numeric(3,2) NOT NULL,
  status_code varchar(2)  NOT NULL REFERENCES m_status(status_code)
);
-- 不具合：GOODS なのに税率 0.08 で登録された受注が 3 件ある（今回のリリースで直す）
INSERT INTO orders VALUES
  (1001,'2026-11-02','FOOD', 1200,0.08,'30'),
  (1002,'2026-11-03','GOODS',5000,0.10,'30'),
  (1003,'2026-11-05','GOODS',3000,0.08,'30'),
  (1004,'2026-11-08','FOOD',  800,0.08,'30'),
  (1005,'2026-11-12','GOODS',4500,0.08,'20'),
  (1006,'2026-11-20','GOODS',2200,0.10,'20'),
  (1007,'2026-12-01','FOOD', 1500,0.08,'10'),
  (1008,'2026-12-02','GOODS',9800,0.08,'10'),
  (1009,'2026-12-03','GOODS',6400,0.10,'10'),
  (1010,'2026-12-04','FOOD',  950,0.08,'90');

-- v1.4.0 で使わなくなる、旧検索画面の設定
CREATE TABLE m_old_search_setting (
  setting_key   varchar(30) PRIMARY KEY,
  setting_value varchar(50) NOT NULL
);
INSERT INTO m_old_search_setting VALUES
  ('old.search.enabled','true'),('old.search.max-rows','500'),('order.list.page-size','50');

-- アプリ（tomcat ユーザー）が読み書きできるようにする
CREATE ROLE tomcat LOGIN;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO tomcat;
ALTER DEFAULT PRIVILEGES IN SCHEMA public GRANT SELECT, INSERT, UPDATE, DELETE ON TABLES TO tomcat;
