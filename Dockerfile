# Cloud Run 배포용: gcloud run deploy --source . 로 이 파일을 써서 빌드한다
FROM python:3.12-slim
WORKDIR /srv
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY app ./app
ENV PORT=8080
CMD exec gunicorn --chdir app -b 0.0.0.0:$PORT -w 2 --threads 4 --timeout 30 server:app
