FROM python:3.12-slim
LABEL org.bytown.seed=$SEED
ARG SEED=22
LABEL org.bytown.course=NET2008
WORKDIR /app
COPY linkwatch.py server.py ./
COPY data/ ./data/
EXPOSE 8822
CMD ["python", "server.py"]
