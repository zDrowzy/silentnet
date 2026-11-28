FROM python:3.12-slim-bookworm

ENV DEBIAN_FRONTEND=noninteractive \
    WINEPREFIX=/opt/wineprefix \
    WINEDEBUG=-all \
    WINEDLLOVERRIDES=mscoree,mshtml= \
    PYTHONUNBUFFERED=1

# xauth: xvfb-run lo necesita. WineHQ >= 10: el 8.0 de bookworm aborta en
# propsys.dll.VariantToString y deja winedbg colgado.
RUN dpkg --add-architecture i386 \
    && apt-get update && apt-get install -y --no-install-recommends \
      ca-certificates curl gnupg xvfb xauth cabextract unzip \
    && mkdir -pm755 /etc/apt/keyrings \
    && curl -fsSL https://dl.winehq.org/wine-builds/winehq.key \
         -o /etc/apt/keyrings/winehq-archive.key \
    && curl -fsSL https://dl.winehq.org/wine-builds/debian/dists/bookworm/winehq-bookworm.sources \
         -o /etc/apt/sources.list.d/winehq-bookworm.sources \
    && apt-get update \
    && apt-get install -y --no-install-recommends winehq-stable \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app

# Python embeddable de Windows. site-packages explicito en el _pth.
RUN mkdir -p /opt/winpy \
    && curl -fsSL -o /tmp/py.zip https://www.python.org/ftp/python/3.12.7/python-3.12.7-embed-amd64.zip \
    && unzip -q /tmp/py.zip -d /opt/winpy && rm /tmp/py.zip \
    && sed -i 's/^#import site/import site/' /opt/winpy/python312._pth \
    && echo 'Lib\site-packages' >> /opt/winpy/python312._pth \
    && mkdir -p /opt/winpy/Lib/site-packages

# El prefix se inicializa ANTES de cualquier wine, una sola vez.
RUN wine --version && timeout 300 xvfb-run -a wineboot -i || true

# Deps: wheels win_amd64 descargadas desde Linux y descomprimidas.
# Nada de red desde Wine: Python 3.12 usa GetAddrInfoExW y Wine responde
# E_INVALIDARG, asi que pip no conecta.
COPY agent-requirements.txt .
RUN timeout 900 pip download --no-cache-dir --only-binary=:all: \
      --platform win_amd64 --python-version 3.12 \
      --implementation cp --abi cp312 --abi abi3 --abi none \
      -d /tmp/wheels -r agent-requirements.txt \
 && cd /opt/winpy/Lib/site-packages \
 && for w in /tmp/wheels/*.whl; do unzip -oq "$w"; done \
 && rm -rf /tmp/wheels

RUN timeout 180 xvfb-run -a wine /opt/winpy/python.exe -c \
    "import PyInstaller, Crypto, PIL, mss, websocket; print('deps ok')"

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
COPY . .

EXPOSE 10000
CMD ["sh", "-c", "exec gunicorn -w 1 --threads 48 -k gthread -b 0.0.0.0:${PORT:-8080} app:app"]
