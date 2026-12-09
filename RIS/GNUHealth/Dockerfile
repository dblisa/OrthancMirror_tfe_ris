FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    python3 \
    python3-dev \
    python3-pip \
    python3-venv \
    postgresql-client \
    expect \
    git \
    curl \
    wget \
    build-essential \
    libpq-dev \
    libxml2-dev \
    libxslt1-dev \
    libffi-dev \
    libssl-dev \
    nodejs \
    npm \
    && rm -rf /var/lib/apt/lists/*

RUN useradd -m -s /bin/bash gnuhealth \
    && mkdir -p /opt/gnuhealth \
    && chown -R gnuhealth:gnuhealth /opt/gnuhealth

COPY --chown=gnuhealth:gnuhealth setup-gnuhealth.sh /usr/local/bin/setup-gnuhealth.sh
COPY --chown=gnuhealth:gnuhealth configure-instance.sh /usr/local/bin/configure-instance.sh
RUN chmod 755 /usr/local/bin/setup-gnuhealth.sh /usr/local/bin/configure-instance.sh

USER gnuhealth
WORKDIR /home/gnuhealth

RUN python3 -m venv /home/gnuhealth/bootstrap-venv \
    && /home/gnuhealth/bootstrap-venv/bin/pip install --no-cache-dir --upgrade pip \
    && /home/gnuhealth/bootstrap-venv/bin/pip install --no-cache-dir gnuhealth-control

ENV PATH="/home/gnuhealth/bootstrap-venv/bin:${PATH}"
ENV PGHOST=database
ENV PGPORT=5432
ENV PGUSER=gnuhealth

# Au premier démarrage, le conteneur attend l'installation.
# Aux redémarrages suivants, il lance directement GNU Health.
CMD ["bash", "-lc", "if [ -f /opt/gnuhealth/.gnuhealth-installed ]; then exec /opt/gnuhealth/his-50/start_gnuhealth; else exec sleep infinity; fi"]
