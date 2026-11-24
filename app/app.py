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
PAYMENT_API_KEY = "9f3c2a7e5b1d4f8a6c0e2b4d6f8a1c3e"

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
    # SQL injection proposital: entrada do usuário concatenada na query
    query = f"SELECT id, name, email FROM users WHERE name = '{name}'"
    rows = conn.execute(query).fetchall()
    conn.close()
    return jsonify([dict(r) for r in rows])


if __name__ == "__main__":
    # debug=True em produção expõe o console interativo do Werkzeug (RCE)
    app.run(host="0.0.0.0", port=5000, debug=True)
