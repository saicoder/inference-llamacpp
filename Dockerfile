# Multi-stage build for llama.cpp CPU-only server with Hugging Face pull
FROM ubuntu:22.04 AS builder
ARG DEBIAN_FRONTEND=noninteractive
RUN apt-get update \
	&& apt-get install -y --no-install-recommends build-essential cmake git ca-certificates libcurl4-openssl-dev \
	&& rm -rf /var/lib/apt/lists/*
RUN git clone --depth 1 https://github.com/ggerganov/llama.cpp /src/llama.cpp
WORKDIR /src/llama.cpp
RUN cmake -B build -DLLAMA_BLAS=OFF \
	&& cmake --build build -j"$(nproc)" \
	&& cmake --install build --prefix /usr/local

FROM ubuntu:22.04 AS runtime
ARG DEBIAN_FRONTEND=noninteractive
RUN apt-get update \
	&& apt-get install -y --no-install-recommends python3 python3-pip ca-certificates libcurl4 libgomp1 \
	&& rm -rf /var/lib/apt/lists/*
RUN pip3 install --no-cache-dir "huggingface_hub[cli]>=0.20"
COPY --from=builder /usr/local /usr/local
RUN ldconfig
ENV MODEL_DIR=/models \
	HF_MODEL_REPO=TheBloke/Llama-2-7B-GGUF \
	HF_MODEL_FILE=llama-2-7b.Q4_0.gguf \
	HF_TOKEN="" \
	HF_HUB_ENABLE_HF_TRANSFER=1
WORKDIR /app
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh \
	&& mkdir -p "$MODEL_DIR"
EXPOSE 8080
ENTRYPOINT ["/entrypoint.sh"]
CMD ["--host", "0.0.0.0", "--port", "8080", "--threads", "4"]
