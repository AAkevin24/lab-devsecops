# Dockerfile com MÁS PRÁTICAS propositais. Sua missão: corrigir (Módulo 2).
FROM python:3.12-slim

ADD . /app
WORKDIR /app


RUN apt-get update
RUN apt-get install -y curl vim wget net-tools
RUN pip install -r app/requirements.txt

EXPOSE 5000

CMD ["python", "app/app.py"]
