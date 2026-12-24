FROM python:3.12-slim
WORKDIR /app
RUN pip install --no-cache-dir PyJWT cryptography
COPY whoami.py mockllm.py /app/
