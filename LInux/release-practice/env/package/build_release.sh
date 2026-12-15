#!/bin/bash
# リリース成果物 order-release-1.4.0.tar.gz を作る（Docker イメージを作るときに実行される）。
# 出力先：/opt/practice/dist
set -eu
OUT=/opt/practice/dist
W=$(mktemp -d)
R=$W/release-1.4.0
F=$R/files
C=$F/WEB-INF/classes/jp/example/order
mkdir -p $OUT $C/{controller,service} $F/WEB-INF/{jsp/order,lib} $F/static/css $R/sql $R/rollback_sql

# ---- リリースノート -------------------------------------------------------
cat > $R/README.txt <<'X'
受注管理システム v1.4.0 リリースノート

[機能追加]
  - 受注データのCSV出力（OrderExportService、export.jsp）
  - 受注に「配送メモ」欄を追加（orders.delivery_note）
  - ステータス「40：返品受付」を追加
[不具合修正]
  - BUG-0412 GOODS（10%対象）の受注が税率8%で登録される不具合を修正。既存データ3件も直す
  - BUG-0415 受注一覧の並び順が日付の古い順になる不具合を修正（list.jsp、OrderService）
  - BUG-0418 受注詳細で配送先の全角文字が化ける不具合を修正（detail.jsp、OrderController）
[廃止]
  - 旧検索画面（OldSearchController、old_search.jsp）と、その設定データ
[その他]
  - 共通ライブラリ order-common を 1.3.0 から 1.4.0 に更新

反映対象は release_list.tsv を正とする。files/ の中身と食い違うときは、作業を止めて開発者に確認すること。
SQL は sql/ の番号順に流す。戻すときは rollback_sql/ を番号の逆順に流す。
X

# ---- リリース対象一覧（パスは /opt/tomcat/webapps/order からの相対パス）----
printf '%s\t%s\t%s\n' \
  区分 パス 備考 \
  更新 WEB-INF/classes/jp/example/order/controller/OrderController.class BUG-0418 \
  更新 WEB-INF/classes/jp/example/order/service/OrderService.class BUG-0415 \
  更新 WEB-INF/classes/application.properties 'app.version と db.schema.version を変更、設定を1つ追加' \
  更新 WEB-INF/jsp/order/list.jsp BUG-0415 \
  更新 WEB-INF/jsp/order/detail.jsp BUG-0418 \
  更新 static/css/order.css 配送メモ欄の見た目 \
  新規 WEB-INF/classes/jp/example/order/service/OrderExportService.class CSV出力 \
  新規 WEB-INF/jsp/order/export.jsp CSV出力 \
  新規 WEB-INF/lib/order-common-1.4.0.jar 共通ライブラリ更新 \
  削除 WEB-INF/classes/jp/example/order/controller/OldSearchController.class 旧検索画面の廃止 \
  削除 WEB-INF/jsp/order/old_search.jsp 旧検索画面の廃止 \
  削除 WEB-INF/lib/order-common-1.3.0.jar 共通ライブラリ更新 \
  対象外 WEB-INF/classes/env.properties '環境ごとの設定。上書き禁止' \
  対象外 upload/ '利用者の業務データ。触らない' \
  > $R/release_list.tsv

# ---- files/（更新・新規のファイル）---------------------------------------
for f in controller/OrderController service/OrderService service/OrderExportService; do
  echo "// dummy class file: ${f##*/}.class  version=1.4.0" > "$C/$f.class"
done
cat > $F/WEB-INF/classes/application.properties <<'X'
# 受注管理システム 共通設定
app.version=1.4.0
db.schema.version=14
order.list.page-size=50
order.export.enabled=true
X
for p in list detail export; do echo "<%-- ${p}.jsp version=1.4.0 --%>" > $F/WEB-INF/jsp/order/$p.jsp; done
echo "dummy jar: order-common version=1.4.0" > $F/WEB-INF/lib/order-common-1.4.0.jar
echo "/* order.css version=1.4.0 */ body{font-size:14px} .delivery-note{color:#555}" > $F/static/css/order.css

# ---- わな：開発者の手元のファイルが、まちがって入っている -------------------
cat > $F/WEB-INF/classes/env.properties <<'X'
# 環境ごとに値がちがう設定。リリースで上書きしてはいけない。
env.name=dev
db.url=jdbc:postgresql://localhost:5432/orderdb_dev
mail.from=order-dev@example.com
X
printf 'Bud1\0dummy' > $F/static/css/.DS_Store

# ---- SQL -----------------------------------------------------------------
cat > $R/sql/01_create_order_export_log.sql <<'X'
-- 01 CSV出力の履歴テーブルを新しく作る
CREATE TABLE order_export_log (
  export_id   serial       PRIMARY KEY,
  exported_at timestamp    NOT NULL DEFAULT now(),
  exported_by varchar(30)  NOT NULL,
  row_count   integer      NOT NULL
);
X
cat > $R/sql/02_alter_orders_add_delivery_note.sql <<'X'
-- 02 受注に配送メモの列を足す
ALTER TABLE orders ADD COLUMN delivery_note varchar(200);
X
cat > $R/sql/03_insert_m_status.sql <<'X'
-- 03 ステータス「返品受付」を足す（想定：1件）
INSERT INTO m_status (status_code, status_name) VALUES ('40', '返品受付');
X
cat > $R/sql/04_update_orders_tax_rate.sql <<'X'
-- 04 BUG-0412 GOODS なのに税率 0.08 の受注を 0.10 に直す（想定：3件）
-- 戻せるように、直す前の行を退避しておく
CREATE TABLE bk_orders_v140 AS
  SELECT * FROM orders WHERE item_type = 'GOODS' AND tax_rate = 0.08;
UPDATE orders SET tax_rate = 0.10 WHERE item_type = 'GOODS' AND tax_rate = 0.08;
X
cat > $R/sql/05_delete_m_old_search_setting.sql <<'X'
-- 05 旧検索画面の設定を消す（想定：2件。order.list.page-size は消さない）
CREATE TABLE bk_m_old_search_setting_v140 AS
  SELECT * FROM m_old_search_setting WHERE setting_key LIKE 'old.search.%';
DELETE FROM m_old_search_setting WHERE setting_key LIKE 'old.search.%';
X
cat > $R/sql/99_update_schema_version.sql <<'X'
-- 99 スキーマ版数を 14 にする（想定：1件）
INSERT INTO schema_version (version, description) VALUES (14, 'v1.4.0');
X

# ---- 戻し用 SQL（番号の逆順に流す）---------------------------------------
cat > $R/rollback_sql/R99_update_schema_version.sql <<'X'
DELETE FROM schema_version WHERE version = 14;
X
cat > $R/rollback_sql/R05_delete_m_old_search_setting.sql <<'X'
INSERT INTO m_old_search_setting SELECT * FROM bk_m_old_search_setting_v140;
DROP TABLE bk_m_old_search_setting_v140;
X
cat > $R/rollback_sql/R04_update_orders_tax_rate.sql <<'X'
UPDATE orders o SET tax_rate = b.tax_rate FROM bk_orders_v140 b WHERE o.order_id = b.order_id;
DROP TABLE bk_orders_v140;
X
cat > $R/rollback_sql/R03_insert_m_status.sql <<'X'
DELETE FROM m_status WHERE status_code = '40';
X
cat > $R/rollback_sql/R02_alter_orders_add_delivery_note.sql <<'X'
ALTER TABLE orders DROP COLUMN delivery_note;
X
cat > $R/rollback_sql/R01_create_order_export_log.sql <<'X'
DROP TABLE order_export_log;
X

tar -C $W -czf $OUT/order-release-1.4.0.tar.gz release-1.4.0
(cd $OUT && sha256sum order-release-1.4.0.tar.gz > order-release-1.4.0.tar.gz.sha256)

# ---- わな：ひとつ前の候補版（rc1）も手元に残っている ----------------------
sed -i 's/version=1.4.0/version=1.4.0-rc1/' $C/service/OrderService.class
tar -C $W -czf $OUT/order-release-1.4.0-rc1.tar.gz release-1.4.0
rm -rf "$W"
ls -l $OUT
