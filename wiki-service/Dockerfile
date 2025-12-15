FROM python:3.13-slim

WORKDIR /wiki-service

COPY FastApiService/ .

RUN pip3 install .
RUN pip3 install asyncpg

CMD ["uvicorn", "app.main:app", "--host", "0.0.0.0", "--port", "8000"]