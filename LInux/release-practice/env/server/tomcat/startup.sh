#!/bin/bash
# 演習用の模擬Tomcatを起動する。tomcat ユーザーで実行すること。
#   sudo -u tomcat /opt/tomcat/bin/startup.sh
CATALINA_BASE=/opt/tomcat
PID_FILE="$CATALINA_BASE/temp/tomcat.pid"

if [ "$(id -un)" != "tomcat" ]; then
  echo "ERROR: tomcat ユーザーで実行してください（例：sudo -u tomcat $0）" >&2
  exit 1
fi
if [ -f "$PID_FILE" ] && kill -0 "$(cat "$PID_FILE")" 2>/dev/null; then
  echo "ERROR: すでに起動しています（PID $(cat "$PID_FILE")）" >&2
  exit 1
fi
cd "$CATALINA_BASE" || exit 1
export CATALINA_BASE
# ps で「java」に見えるように、プロセス名を java にして起動する
nohup bash -c "exec -a java python3 $CATALINA_BASE/bin/catalina.py -Dcatalina.base=$CATALINA_BASE org.apache.catalina.startup.Bootstrap start" \
  >> "$CATALINA_BASE/logs/catalina.out" 2>&1 &
echo $! > "$PID_FILE"
echo "Tomcat started."
