#!/bin/bash
# 疑似サーバーに、リリース前の状態（受注管理システム v1.3.0）を作る。
# コンテナの初回起動時に、root で1回だけ実行される。
set -eu
ENV_NAME="$1"            # stg または prd
T=/opt/tomcat
APP=$T/webapps/order
C=$APP/WEB-INF/classes/jp/example/order

mkdir -p $T/{bin,conf,logs,temp} $C/{controller,service,dao} \
         $APP/WEB-INF/{jsp/order,lib} $APP/static/{css,js} $APP/upload/2026/11 $APP/upload/2026/12

cp /opt/practice/server/tomcat/{startup.sh,shutdown.sh,catalina.py} $T/bin/

# Java の class ファイル（演習用のダミー。中身はテキスト）
for f in controller/OrderController controller/OldSearchController \
         service/OrderService service/PriceCalculator dao/OrderDao; do
  echo "// dummy class file: ${f##*/}.class  version=1.3.0" > "$C/$f.class"
done
echo "dummy jar: order-common version=1.3.0" > $APP/WEB-INF/lib/order-common-1.3.0.jar
echo "dummy jar: postgresql-42.7.3"           > $APP/WEB-INF/lib/postgresql-42.7.3.jar

# JSP
cat > $APP/index.jsp <<'X'
<%@ page contentType="text/html; charset=UTF-8" %>
<html><body><a href="order/list">受注一覧</a></body></html>
X
for p in list detail old_search; do
  echo "<%-- ${p}.jsp version=1.3.0 --%>" > $APP/WEB-INF/jsp/order/$p.jsp
done
echo '<web-app version="4.0"><!-- version=1.3.0 --></web-app>' > $APP/WEB-INF/web.xml

# 設定ファイル
cat > $APP/WEB-INF/classes/application.properties <<'X'
# 受注管理システム 共通設定
app.version=1.3.0
db.schema.version=13
order.list.page-size=50
X
cat > $APP/WEB-INF/classes/env.properties <<X
# 環境ごとに値がちがう設定。リリースで上書きしてはいけない。
env.name=${ENV_NAME}
db.url=jdbc:postgresql://localhost:5432/orderdb
mail.from=order-${ENV_NAME}@example.com
X

# 静的ファイル
echo "/* order.css version=1.3.0 */ body{font-size:14px}" > $APP/static/css/order.css
echo "// order.js version=1.3.0"                          > $APP/static/js/order.js

# 利用者がアップロードした業務データ（リリースで消してはいけない）
for i in 1 2 3; do echo "受注添付ファイル 2026-11 No.$i" > $APP/upload/2026/11/attach_00$i.pdf; done
for i in 4 5;   do echo "受注添付ファイル 2026-12 No.$i" > $APP/upload/2026/12/attach_00$i.pdf; done

# 少し古い日付にしておく（あとで「何が変わったか」を見分けやすくするため）
find $T -exec touch -d '2026-10-01 09:00:00' {} +

chown -R tomcat:tomcat $T
chmod 750 $T $T/bin $T/webapps $T/logs $T/temp
find $APP -type d -exec chmod 750 {} +
find $APP -type f -exec chmod 640 {} +
chmod 750 $T/bin/*.sh $T/bin/catalina.py
