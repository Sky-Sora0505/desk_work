# 演習用の疑似サーバー（作業PC・検証サーバー・本番サーバーで共通のイメージ）
FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive LANG=C.UTF-8 TZ=Asia/Tokyo
RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      openssh-server openssh-client rsync sudo postgresql python3 curl ca-certificates \
      less vim-tiny tree iproute2 procps psmisc lsof file tzdata \
 && rm -rf /var/lib/apt/lists/*

COPY server/  /opt/practice/server/
COPY package/ /opt/practice/package/
COPY tools/   /opt/practice/tools/
COPY entrypoint.sh /opt/practice/entrypoint.sh
RUN chmod +x /opt/practice/*.sh /opt/practice/*/*.sh \
 && /opt/practice/package/build_release.sh

ENTRYPOINT ["/opt/practice/entrypoint.sh"]
