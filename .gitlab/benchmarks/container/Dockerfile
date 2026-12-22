FROM registry.ddbuild.io/images/benchmarking-platform-tools-ubuntu:latest

RUN wget -O sirun.tar.gz https://github.com/DataDog/sirun/releases/download/v0.1.10/sirun-v0.1.10-x86_64-unknown-linux-musl.tar.gz \
	&& tar -xzf sirun.tar.gz \
	&& rm sirun.tar.gz \
	&& mv sirun /usr/bin/sirun

# wasm-pack runs wasm-opt on the built wasm, and downloads it from GitHub
# releases when it is not already on PATH. The benchmark runners route
# outbound traffic through the egress proxy, which blocks GitHub release
# downloads, so pre-install the binaryen release wasm-pack pins (version_130).
RUN wget -O binaryen.tar.gz https://github.com/WebAssembly/binaryen/releases/download/version_130/binaryen-version_130-x86_64-linux.tar.gz \
	&& tar -xzf binaryen.tar.gz \
	&& rm binaryen.tar.gz \
	&& mv binaryen-version_130/bin/wasm-opt /usr/local/bin/wasm-opt \
	&& rm -rf binaryen-version_130

# nvm works much better with bash than sh
SHELL ["/bin/bash", "--login", "-c"]

WORKDIR /app

ENV NVM_DIR=/usr/local/nvm


# This list of installed Node.js versions should include all versions used by any active release line
RUN mkdir -p /usr/local/nvm 
RUN wget -q -O - https://raw.githubusercontent.com/nvm-sh/nvm/v0.35.3/install.sh | bash \
    && . $NVM_DIR/nvm.sh \
    && nvm install --no-progress 18.16.1 \
    && nvm install --no-progress 20.4.0 \
    && nvm install --no-progress 22.10.0 \
    && nvm alias default 22 \
    && nvm use 22

RUN curl https://sh.rustup.rs -sSf | sh -s -- --default-toolchain stable -y

RUN cargo install wasm-pack
