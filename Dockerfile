FROM ghcr.io/saladtechnologies/comfyui-api:comfy0.7.0-api1.16.1-torch2.8.0-cuda12.8-runtime

# Manifest: models + custom nodes are downloaded at container startup.
COPY manifest.yaml .
ENV MANIFEST=manifest.yaml

# Warmup: pre-load the checkpoint into VRAM before /ready returns 200.
COPY warmup_workflow.json .
ENV WARMUP_PROMPT_FILE=warmup_workflow.json

# Keep the model cache within the 50 GB container storage.
ENV LRU_CACHE_SIZE_GB=40

CMD ["./comfyui-api"]
