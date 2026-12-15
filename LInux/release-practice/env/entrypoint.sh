#!/bin/bash
# コンテナの起動スクリプト。ROLE（workpc / stg / prd）で動きを変える。
set -eu
ROLE="${ROLE:?ROLE を指定してください}"
KEYS=/keys    # 作業PCの公開鍵を、サーバーへ渡すための共有ボリューム

# ---- 共通：作業者ユーザー ope（sudo 可）-----------------------------------
if ! id ope >/dev/null 2>&1; then
  useradd -m -s /bin/bash ope
  echo 'ope ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/ope
  chmod 440 /etc/sudoers.d/ope
fi
cp /opt/practice/tools/profile.sh /etc/profile.d/practice.sh
grep -q practice.sh /home/ope/.bashrc || echo '. /etc/profile.d/practice.sh' >> /home/ope/.bashrc
mkdir -p /etc/practice && echo "$ROLE" > /etc/practice/env_name

if [ "$ROLE" = "workpc" ]; then
  # ---- 作業PC：鍵を作り、リリース成果物を受け取った状態にする -------------
  if [ ! -f /home/ope/.ssh/id_ed25519 ]; then
    su - ope -c "mkdir -p ~/.ssh && chmod 700 ~/.ssh && ssh-keygen -q -t ed25519 -N '' -f ~/.ssh/id_ed25519"
    mkdir -p /home/ope/release
    cp /opt/practice/dist/* /home/ope/release/
    chown -R ope:ope /home/ope/release
  fi
  cp /home/ope/.ssh/id_ed25519.pub $KEYS/ope.pub
  echo "workpc ready"
  exec sleep infinity
fi

# ---- 検証・本番サーバー -----------------------------------------------------
for _ in $(seq 1 60); do [ -f $KEYS/ope.pub ] && break; sleep 1; done
mkdir -p /home/ope/.ssh
cp $KEYS/ope.pub /home/ope/.ssh/authorized_keys
chown -R ope:ope /home/ope/.ssh && chmod 700 /home/ope/.ssh && chmod 600 /home/ope/.ssh/authorized_keys

if [ ! -f /etc/practice/initialized ]; then
  useradd -r -m -d /home/tomcat -s /usr/sbin/nologin tomcat
  /opt/practice/server/init_app.sh "$ROLE"
  pg_ctlcluster 16 main start
  su - postgres -c "psql -q -v ON_ERROR_STOP=1 -f /opt/practice/server/init_db.sql" >/dev/null
  mkdir -p /backup && chmod 755 /backup
  [ "$ROLE" = "prd" ] && cp /opt/practice/tools/motd_prd /etc/motd
  [ "$ROLE" = "stg" ] && cp /opt/practice/tools/motd_stg /etc/motd
  touch /etc/practice/initialized
else
  pg_ctlcluster 16 main start
fi

mkdir -p /run/sshd && ssh-keygen -A >/dev/null
/usr/sbin/sshd
runuser -u tomcat -- /opt/tomcat/bin/startup.sh >/dev/null
echo "$ROLE ready"
exec sleep infinity
