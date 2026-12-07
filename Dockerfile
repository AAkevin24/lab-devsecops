# Dockerfile com MÁS PRÁTICAS propositais. Sua missão: corrigir (Módulo 2).
FROM python:3.12-slim

ADD . /app
WORKDIR /app


RUN apt-get update
RUN apt-get install -y curl vim wget net-tools
RUN pip install -r app/requirements.txt

RUN useradd --create-home --uid 10001 --shell /usr/sbin/nologin appuser
USER appuser

EXPOSE 5000

CMD ["gunicorn", "--bind", "0.0.0.0:5000", "--workers", "2", "--chdir", "app", "app:app"]
