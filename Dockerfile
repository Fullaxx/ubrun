# ------------------------------------------------------------------------------
# Pull base image
FROM ubuntu:noble
LABEL author="Brett Kuskie <fullaxx@gmail.com>"

# ------------------------------------------------------------------------------
# Set environment variables
ENV DEBIAN_FRONTEND=noninteractive
ENV VIRTUAL_ENV=/opt/venv
ENV PATH="/opt/venv/bin:$PATH"
ENV GOPATH="/opt/go"
ENV GOBIN="/opt/go/bin"
ENV GOMODCACHE="/opt/go/pkg/mod"
ENV GOCACHE="/opt/go/cache"
ENV PATH="/opt/go/bin:/usr/local/go/bin:${PATH}"

# ------------------------------------------------------------------------------
# Prepare Python requirements.txt and scripts
COPY requirements.txt /install/requirements.txt
COPY scripts /install/scripts

# ------------------------------------------------------------------------------
# Create a docker image suitable for runtime
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
      ca-certificates \
      calc \
      curl \
      dtach \
      hping3 \
      iproute2 \
      iputils-ping \
      jq \
      less \
      libcurl4t64 \
      libevent-2.1-7t64 \
      libgcrypt20 \
      libhiredis1.1.0 \
      libmicrohttpd12t64 \
      libnet1 \
      libpcap0.8t64 \
      libssl3t64 \
      libwebsockets19t64 \
      libxml2 \
      libzmq5 \
      lbzip2 \
      lrzip \
      lsof \
      nano \
      net-tools \
      pbzip2 \
      pcaputils \
      pigz \
      pixz \
      plzip \
      pv \
      python3-dev \
      python3-pip \
      python3-venv \
      run-one \
      screen \
      silversearcher-ag \
      sqlite3 \
      supervisor \
      tcpdump \
      tmux \
      tshark \
      unzip \
      vim-tiny \
      wget \
      xxhash \
      zip \
      zlib1g \
      zstd && \
    python3 -m venv /opt/venv && \
    /opt/venv/bin/pip install -r /install/requirements.txt && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/* /var/tmp/* /tmp/*

# ------------------------------------------------------------------------------
# Install golang
RUN /install/scripts/add_golang.sh

# ------------------------------------------------------------------------------
# Pre-stage the Go module cache (mirrors the pip pre-staging above)
COPY go.mod go.sum /install/
RUN cd /install && go mod download

# ------------------------------------------------------------------------------
# Lock Go to fully offline operation now that toolchain/cache are staged.
# Deliberately NOT set earlier: GOPROXY=off would break the network-dependent
# RUN steps above if set that early.
ENV GOTOOLCHAIN="local"
ENV GOFLAGS="-mod=readonly"
ENV GOPROXY="off"

# ------------------------------------------------------------------------------
# Define default command
CMD ["/bin/bash"]
