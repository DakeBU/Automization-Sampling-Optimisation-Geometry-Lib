FROM ubuntu:24.04@sha256:fe81560990fae86dc4743202b2cb4d3df98d0bcf949173cecef15ce1127ef852
# The minimal base may lack TLS roots. APT uses the build host's public CA
# certificates only during this layer; the base image supplies Ubuntu's archive keyring.
RUN --mount=type=secret,id=apt-ca,required=true,mode=0444 \
    sed -i.orig -e 's|^URIs: http://archive\.ubuntu\.com/ubuntu|URIs: https://azure.archive.ubuntu.com/ubuntu|' \
        -e 's|^URIs: http://security\.ubuntu\.com/ubuntu|URIs: https://azure.archive.ubuntu.com/ubuntu|' \
        /etc/apt/sources.list.d/ubuntu.sources \
    && apt-get -o Acquire::https::CAInfo=/run/secrets/apt-ca -o APT::Update::Error-Mode=any update \
    && DEBIAN_FRONTEND=noninteractive apt-get -o Acquire::https::CAInfo=/run/secrets/apt-ca \
        install -y --no-install-recommends python3 git libgmp10 libatomic1 libuv1t64 libcap2 libstdc++6 \
    && mv /etc/apt/sources.list.d/ubuntu.sources.orig /etc/apt/sources.list.d/ubuntu.sources \
    && rm -rf /var/lib/apt/lists/*
RUN install -d -m 0755 -o 1000 -g 1000 /home/bench
ENV PATH="/opt/lean/bin:/usr/bin:/bin" HOME="/home/bench" LD_LIBRARY_PATH="/opt/lean/lib/lean:/opt/lean/lib"
USER 1000:1000
WORKDIR /work
