# syntax=docker/dockerfile:1
# Dockerfile corrigido: multi-stage, base fixada, usuário não-root, sem segredos.

# ---------- Estágio 1: build (instala dependências num virtualenv) ----------
FROM python:3.12-slim AS builder
# Dica: em produção, fixe também pelo digest:
# FROM python:3.12-slim@sha256:<digest>   (pegue com: docker buildx imagetools inspect python:3.12-slim)

WORKDIR /build
RUN python -m venv /opt/venv
ENV PATH="/opt/venv/bin:$PATH"

# Copia SÓ o requirements primeiro: aproveita o cache de camadas
COPY app/requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# ---------- Estágio 2: runtime (imagem final enxuta) ----------
FROM python:3.12-slim

ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1 \
    PATH="/opt/venv/bin:$PATH" \
    DB_PATH=/tmp/app.db

# Usuário sem privilégios, com UID numérico (exigido pelo runAsNonRoot do K8s)
RUN groupadd --gid 10001 app && useradd --uid 10001 --gid app --no-create-home --shell /usr/sbin/nologin app

WORKDIR /app
COPY --from=builder /opt/venv /opt/venv
COPY --chown=10001:10001 app/app.py .

USER 10001
EXPOSE 8000

HEALTHCHECK --interval=30s --timeout=3s --start-period=5s \
  CMD python -c "import urllib.request; urllib.request.urlopen('http://127.0.0.1:8000/health')" || exit 1

# SECRET_KEY NÃO fica aqui: é injetada em tempo de execução (docker run -e / Secret do K8s)
CMD ["gunicorn", "--bind", "0.0.0.0:8000", "--workers", "2", "--access-logfile", "-", "app:app"]
