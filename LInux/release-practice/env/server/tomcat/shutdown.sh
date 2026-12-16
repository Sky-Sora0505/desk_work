#!/bin/bash
# 演習用の模擬Tomcatを停止する。tomcat ユーザーで実行すること。
#   sudo -u tomcat /opt/tomcat/bin/shutdown.sh
CATALINA_BASE=/opt/tomcat
PID_FILE="$CATALINA_BASE/temp/tomcat.pid"

if [ "$(id -un)" != "tomcat" ]; then
  echo "ERROR: tomcat ユーザーで実行してください（例：sudo -u tomcat $0）" >&2
  exit 1
fi
# 本番は、業務停止の連絡（/etc/practice/business_closed）があるまで止めてはいけない
if [ "$(cat /etc/practice/env_name 2>/dev/null)" = "prd" ] && [ ! -f /etc/practice/business_closed ]; then
  echo "ERROR: 業務時間中です。業務停止の連絡を受けるまで、本番のアプリを止めてはいけません。" >&2
  exit 1
fi
if [ ! -f "$PID_FILE" ] || ! kill -0 "$(cat "$PID_FILE")" 2>/dev/null; then
  echo "Tomcat は起動していません。"
  rm -f "$PID_FILE"
  exit 0
fi
kill "$(cat "$PID_FILE")"
for _ in 1 2 3 4 5 6 7 8 9 10; do
  kill -0 "$(cat "$PID_FILE")" 2>/dev/null || break
  sleep 1
done
rm -f "$PID_FILE"
echo "$(date '+%d-%b-%Y %H:%M:%S.000') INFO [main] Stopping service [Catalina]" >> "$CATALINA_BASE/logs/catalina.out"
echo "Tomcat stopped."
