# Dockerfile com MÁS PRÁTICAS propositais. Sua missão: corrigir (Módulo 2).
FROM python:latest

ADD . /app
WORKDIR /app

ENV SECRET_KEY=Zq8vR2mXk4Tn7Pw1Ls9Yd3Hc6Gf0Jb5A
ENV DB_PASSWORD=Pr0d#Senha!2026xyz

RUN apt-get update
RUN apt-get install -y curl vim wget net-tools
RUN pip install -r app/requirements.txt

EXPOSE 5000

CMD ["python", "app/app.py"]
