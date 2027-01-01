# Upgradarr: one small container with its own ffprobe and MediaInfo.
FROM python:3.13-slim@sha256:8ecf205d1da0963036b80808e1d91b2a92c6eb305ecf9e663b5b4934e33d0f1f

RUN apt-get update \
 && apt-get install -y --no-install-recommends ffmpeg=7:7.1.6-0+deb13u1 mediainfo=25.04-1 \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY requirements.lock .
RUN pip install --no-cache-dir --require-hashes --only-binary :all: -r requirements.lock

COPY src/ /app/src/
COPY scripts/ /app/scripts/

ENV PYTHONPATH=/app/src \
    PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    UPGRADARR_CONFIG=/config/config.yml

# Runs as an ordinary user, never as root: the entrypoint drops to PUID:PGID
# (or keeps the user given with "user:" in compose / --user).
COPY docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN chmod 755 /usr/local/bin/docker-entrypoint.sh && mkdir /config && chown 1000:1000 /config
ENV PUID=1000 PGID=1000

VOLUME /config
EXPOSE 7373

HEALTHCHECK --interval=60s --timeout=5s --start-period=20s --retries=3 \
  CMD python -c "import urllib.request,sys; sys.exit(0 if urllib.request.urlopen('http://127.0.0.1:7373/healthz', timeout=4).status == 200 else 1)"

ENTRYPOINT ["docker-entrypoint.sh"]
CMD ["python", "-m", "upgradarr", "serve"]
