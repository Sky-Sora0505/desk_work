#!/bin/bash
# 講師役が使う：わざとトラブルを起こす（問題12用）。root で実行する。
#   docker compose exec app-stg01 /opt/practice/tools/trouble.sh 1
set -eu
T=/opt/tomcat
APP=$T/webapps/order
restart() {
  runuser -u tomcat -- $T/bin/shutdown.sh >/dev/null || true
  runuser -u tomcat -- $T/bin/startup.sh  >/dev/null
}
case "${1:-}" in
  1) # 権限：root でコピーしたことにする
     f=$APP/WEB-INF/classes/jp/example/order/service/OrderService.class
     chown root:root "$f"; chmod 600 "$f"; restart
     echo "トラブル1を起こしました：アプリが起動しません" ;;
  2) # ポート：別のプロセスが 8080 番を使っている
     runuser -u tomcat -- $T/bin/shutdown.sh >/dev/null || true
     nohup runuser -u nobody -- python3 -m http.server 8080 --directory /tmp >/dev/null 2>&1 &
     sleep 1
     runuser -u tomcat -- $T/bin/startup.sh >/dev/null
     echo "トラブル2を起こしました：アプリが起動しません" ;;
  3) # ディスク：古いログがたまっている
     for d in 01 02 03 04 05; do
       f=$T/logs/catalina.2026-09-$d.log
       yes "2026-09-$d INFO [http-nio-8080-exec-1] dummy access log line for practice" | head -c 20M > "$f"
       chown tomcat:tomcat "$f"; chmod 640 "$f"; touch -d "2026-09-$d 23:59" "$f"
     done
     echo "トラブル3を起こしました：「/opt/tomcat の容量が足りない」と言われています" ;;
  *) echo "使い方: $0 1|2|3" >&2; exit 1 ;;
esac
