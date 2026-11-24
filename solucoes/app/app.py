"""Aplicação de exemplo do laboratório DevSecOps (versão corrigida)."""
import os
import sqlite3

from flask import Flask, jsonify, request

SECRET_KEY = os.environ.get("SECRET_KEY")
if not SECRET_KEY:
    raise RuntimeError("ERRO FATAL: variável de ambiente SECRET_KEY não definida")

# CORREÇÃO: segredo vem do ambiente (injetado via Secret do K8s / Secrets Manager),
# nunca fica no código. Lembre-se de REVOGAR a chave que vazou no histórico do Git.
PAYMENT_API_KEY = os.environ.get("PAYMENT_API_KEY", "")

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
    # CORREÇÃO: query parametrizada; o driver trata a entrada como dado, não como SQL
    rows = conn.execute("SELECT id, name, email FROM users WHERE name = ?", (name,)).fetchall()
    conn.close()
    return jsonify([dict(r) for r in rows])


if __name__ == "__main__":
    # CORREÇÃO: sem debug; em produção quem serve a app é o gunicorn
    app.run(host="127.0.0.1", port=5000, debug=False)
