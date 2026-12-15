# ------------------------------------------------------------------------------
# Build qlibc in a throwaway stage. ubrun carries no build toolchain of its
# own (no gcc/make) -- qlibc isn't an Ubuntu package, so it has to be built
# from source somewhere, and only the compiled library needs to end up in
# the final image below (COPY --from=qlibc-builder), not the toolchain that
# built it. Same source/version as brettdev's and ubdev's scripts/add_qlibc.sh.
FROM ubuntu:26.04 AS qlibc-builder
ENV DEBIAN_FRONTEND=noninteractive
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
      build-essential \
      ca-certificates \
      curl \
      doxygen && \
    rm -rf /var/lib/apt/lists/*
COPY scripts/add_qlibc.sh /install/scripts/add_qlibc.sh
RUN /install/scripts/add_qlibc.sh

# ------------------------------------------------------------------------------
# Base Image : Ubuntu 26.04 LTS (Resolute Raccoon)
# Support    : Apr 2026 - May 2031
FROM ubuntu:26.04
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
# PIP_NO_CACHE_DIR=1 keeps pip's download cache out of the image (PYTHON_VENV.md)
RUN apt-get update && \
    apt-get install -y --no-install-recommends \
      ca-certificates \
      calc \
      curl \
      dtach \
      gdu \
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
      libnet9 \
      libpcap0.8t64 \
      libssl3t64 \
      libwebsockets19t64 \
      libxml2-16 \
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
      unar \
      unzip \
      vim-tiny \
      wget \
      xxhash \
      zip \
      zlib1g \
      zstd && \
    python3 -m venv /opt/venv && \
    PIP_NO_CACHE_DIR=1 /opt/venv/bin/pip install -r /install/requirements.txt && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/* /var/tmp/* /tmp/*

# ------------------------------------------------------------------------------
# Install qlibc (compiled in the qlibc-builder stage above --
# no build toolchain needed here, just the resulting shared library
# and its ldconfig search-path registration)
# Whole-dir copy is safe: apart from qlibc's output, /usr/lib64 holds only
# libc6's loader symlink (ld-linux-x86-64.so.2), identical in both stages,
# so copying it over changes nothing.
COPY --from=qlibc-builder /usr/lib64/ /usr/lib64/
COPY --from=qlibc-builder /etc/ld.so.conf.d/qlibc.conf /etc/ld.so.conf.d/qlibc.conf
RUN ldconfig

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
