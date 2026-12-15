#!/bin/bash
# 講師役（または自分）が使う：本番の「業務停止」を知らせる／終わらせる。
#   docker compose exec app-prd01 /opt/practice/tools/night.sh start
#   docker compose exec app-prd01 /opt/practice/tools/night.sh end
case "${1:-}" in
  start) touch /etc/practice/business_closed
         echo "【連絡】22:00 業務を停止しました。リリース作業を始めてください。" | tee /etc/practice/notice ;;
  end)   rm -f /etc/practice/business_closed
         echo "【連絡】業務を再開します。" | tee /etc/practice/notice ;;
  *)     echo "使い方: $0 start|end" >&2; exit 1 ;;
esac
