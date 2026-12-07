"""
Aplicação de exemplo do laboratório DevSecOps.

ATENÇÃO: este código contém vulnerabilidades PROPOSITAIS para fins de estudo.
Não use em produção.
"""
import os
import sqlite3

from flask import Flask, jsonify, request

# A aplicação exige a variável SECRET_KEY. Sem ela, encerra com erro.
SECRET_KEY = os.environ.get("SECRET_KEY")
if not SECRET_KEY:
    raise RuntimeError("ERRO FATAL: variável de ambiente SECRET_KEY não definida")

# Chave de API "esquecida" no código (vulnerabilidade proposital)
PAYMENT_API_KEY = os.environ.get("PAYMENT_API_KEY")

DB_PATH = os.environ.get("DB_PATH", "/tmp/app.db")

app = Flask(__name__)
app.config["SECRET_KEY"] = SECRET_KEY


def get_db():
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    return conn


def init_db():
    conn = get_db()
    conn.execute("CREATE TABLE IF NOT EXISTS users (id INTEGER PRIMARY KEY, name TEXT, email TEXT)")
    if conn.execute("SELECT COUNT(*) FROM users").fetchone()[0] == 0:
        conn.executemany(
            "INSERT INTO users (name, email) VALUES (?, ?)",
            [("ana", "ana@exemplo.com"), ("bruno", "bruno@exemplo.com"), ("carla", "carla@exemplo.com")],
        )
    conn.commit()
    conn.close()


init_db()


@app.route("/health")
def health():
    return jsonify(status="ok")


@app.route("/users")
def users():
    name = request.args.get("name", "")
    conn = get_db()
    rows = conn.execute("SELECT id, name, email FROM users WHERE name = ?", (name,)).fetchall()
    conn.close()
    return jsonify([dict(r) for r in rows])


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=False)  # nosemgrep: python.flask.security.audit.app-run-param-config.avoid_app_run_with_bad_host -- roda em container, precisa escutar em todas as interfaces
