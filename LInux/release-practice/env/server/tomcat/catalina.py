#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
演習用の「模擬Tomcat」。本物の Tomcat ではない。

起動時に webapps/order の中身と DB を確かめ、問題があれば
logs/catalina.out に SEVERE を出して /order を 404 にする。
問題がなければ 8080 番で /order/health に答える。

確かめること（リリースのミスに気づけるようにするため）
  1. application.properties に app.version と db.schema.version がある
  2. env.properties の env.name が、このサーバーの環境名と同じ
  3. WEB-INF/lib の order-common-*.jar がちょうど1つ
  4. webapps/order の下のファイルを、tomcat ユーザーがすべて読める
  5. DB の schema_version の最大値が db.schema.version と同じ
  6. app.version ごとに、あるべきファイルがあり、ないはずのファイルがない
"""
import glob
import http.server
import json
import os
import subprocess
import sys
import time

BASE = os.environ.get("CATALINA_BASE", "/opt/tomcat")
APP = os.path.join(BASE, "webapps", "order")
LOG = os.path.join(BASE, "logs", "catalina.out")
ENV_NAME_FILE = "/etc/practice/env_name"
PORT = 8080

# app.version ごとの「あるべきファイル」と「あってはいけないファイル」
CLASSES = "WEB-INF/classes/jp/example/order"
REQUIRED = {
    "1.4.0": [
        CLASSES + "/service/OrderExportService.class",
        "WEB-INF/jsp/order/export.jsp",
    ],
}
FORBIDDEN = {
    "1.4.0": [
        CLASSES + "/controller/OldSearchController.class",
        "WEB-INF/jsp/order/old_search.jsp",
    ],
}


def log(level, msg):
    ts = time.strftime("%d-%b-%Y %H:%M:%S.000")
    with open(LOG, "a", encoding="utf-8") as f:
        f.write(f"{ts} {level} [main] {msg}\n")


def read_props(path):
    props = {}
    with open(path, encoding="utf-8") as f:
        for line in f:
            line = line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            k, v = line.split("=", 1)
            props[k.strip()] = v.strip()
    return props


def check():
    """問題のリストを返す。空なら正常。"""
    errors = []

    # 4. 読めないファイル（先に確かめる。読めないと他の確認もできない）
    for root, dirs, files in os.walk(APP):
        if "upload" in root.split(os.sep):
            continue
        for d in dirs:
            p = os.path.join(root, d)
            if not os.access(p, os.R_OK | os.X_OK):
                errors.append(f"java.io.FileNotFoundException: {p} (Permission denied)")
        for name in files:
            p = os.path.join(root, name)
            if not os.access(p, os.R_OK):
                errors.append(f"java.io.FileNotFoundException: {p} (Permission denied)")
    if errors:
        return errors, {}

    # 1. application.properties
    app_props_path = os.path.join(APP, "WEB-INF/classes/application.properties")
    if not os.path.exists(app_props_path):
        return [f"java.io.FileNotFoundException: {app_props_path} (No such file or directory)"], {}
    props = read_props(app_props_path)
    for key in ("app.version", "db.schema.version"):
        if key not in props:
            errors.append(f"IllegalStateException: application.properties に {key} がありません")
    version = props.get("app.version", "?")

    # 2. env.properties
    env_props_path = os.path.join(APP, "WEB-INF/classes/env.properties")
    expected_env = open(ENV_NAME_FILE).read().strip() if os.path.exists(ENV_NAME_FILE) else "?"
    if not os.path.exists(env_props_path):
        errors.append(f"java.io.FileNotFoundException: {env_props_path} (No such file or directory)")
    else:
        env = read_props(env_props_path).get("env.name", "?")
        if env != expected_env:
            errors.append(
                f"IllegalStateException: env.properties の env.name={env} ですが、"
                f"このサーバーは {expected_env} です（別の環境の設定ファイルで上書きしていませんか）"
            )

    # 3. jar の重複
    jars = sorted(glob.glob(os.path.join(APP, "WEB-INF/lib/order-common-*.jar")))
    if len(jars) != 1:
        names = ", ".join(os.path.basename(j) for j in jars) or "なし"
        errors.append(f"java.lang.LinkageError: order-common の jar が {len(jars)} 個あります（{names}）")

    # 6. あるべきファイル・ないはずのファイル
    for rel in REQUIRED.get(version, []):
        if not os.path.exists(os.path.join(APP, rel)):
            errors.append(f"java.lang.ClassNotFoundException / FileNotFound: {rel} がありません")
    for rel in FORBIDDEN.get(version, []):
        if os.path.exists(os.path.join(APP, rel)):
            errors.append(
                f"org.springframework.beans.factory.BeanCreationException: {rel} は "
                f"v{version} では削除されているはずです"
            )

    # 5. DB のスキーマのバージョン
    try:
        out = subprocess.run(
            ["psql", "-d", "orderdb", "-tAc", "SELECT max(version) FROM schema_version"],
            capture_output=True, text=True, timeout=10,
        )
        if out.returncode != 0:
            errors.append("org.postgresql.util.PSQLException: " + out.stderr.strip())
        else:
            db_ver = out.stdout.strip()
            if db_ver != props.get("db.schema.version"):
                errors.append(
                    f"IllegalStateException: DB のスキーマ版数={db_ver}、"
                    f"アプリが必要とする版数={props.get('db.schema.version')}"
                )
    except Exception as e:  # noqa: BLE001  演習用なので、何が起きてもログに出す
        errors.append(f"org.postgresql.util.PSQLException: {e}")

    return errors, {"version": version, "env": expected_env}


class Handler(http.server.BaseHTTPRequestHandler):
    ok = False
    info = {}

    def do_GET(self):
        if self.ok and self.path.rstrip("/") in ("/order", "/order/health"):
            body = json.dumps({"status": "UP", **self.info}, ensure_ascii=False).encode()
            self.send_response(200)
        elif self.ok and self.path.startswith("/order"):
            body = b"order app"
            self.send_response(200)
        else:
            body = b"HTTP Status 404 - Not Found"
            self.send_response(404)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, fmt, *args):
        with open(os.path.join(BASE, "logs", "localhost_access_log.txt"), "a") as f:
            f.write("%s - %s\n" % (self.address_string(), fmt % args))


def main():
    start = time.time()
    log("INFO", "Server version name:   Apache Tomcat/9.0 (practice)")
    log("INFO", f"CATALINA_BASE:         {BASE}")
    log("INFO", "Deploying web application directory [/opt/tomcat/webapps/order]")
    errors, info = check()
    if errors:
        for e in errors:
            log("SEVERE", e)
        log("SEVERE", "Context [/order] startup failed due to previous errors")
    else:
        log("INFO", f"order app version {info['version']} started (env={info['env']})")
    Handler.ok = not errors
    Handler.info = info
    try:
        server = http.server.ThreadingHTTPServer(("0.0.0.0", PORT), Handler)
    except OSError as e:
        log("SEVERE", f"Failed to initialize end point associated with ProtocolHandler [http-nio-{PORT}]: {e}")
        sys.exit(1)
    log("INFO", f"Server startup in [{int((time.time() - start) * 1000)}] milliseconds")
    server.serve_forever()


if __name__ == "__main__":
    main()
