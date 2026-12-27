FROM ghcr.io/saladtechnologies/comfyui-api:comfy0.7.0-api1.16.1-torch2.8.0-cuda12.8-runtime

# --- Impact Pack + Subpack baked in at build time (GitHub Actions) ---
# Reason: first Salad boot timed out downloading nvidia-nvjitlink at
# container startup (UV_HTTP_TIMEOUT 30s on a residential node).
# Baking moves that download to the build, where bandwidth/timeout
# are not the Salad node's problem. FaceDetailer also needs the
# Subpack (UltralyticsDetectorProvider, split out since Impact
# Pack V8.0) and a YOLO face model (see manifest.yaml).
ENV UV_HTTP_TIMEOUT=300 PIP_DEFAULT_TIMEOUT=300
RUN set -eux; \
    ls /opt/ComfyUI; \
    which python3; python3 --version; \
    python3 -c "import torch; print(torch.__version__)"; \
    git clone --depth 1 https://github.com/ltdrdata/ComfyUI-Impact-Pack \
      /opt/ComfyUI/custom_nodes/comfyui-impact-pack; \
    git clone --depth 1 https://github.com/ltdrdata/ComfyUI-Impact-Subpack \
      /opt/ComfyUI/custom_nodes/comfyui-impact-subpack; \
    python3 -m pip install --no-cache-dir \
      -r /opt/ComfyUI/custom_nodes/comfyui-impact-pack/requirements.txt; \
    if [ -f /opt/ComfyUI/custom_nodes/comfyui-impact-subpack/requirements.txt ]; then \
      python3 -m pip install --no-cache-dir \
        -r /opt/ComfyUI/custom_nodes/comfyui-impact-subpack/requirements.txt; \
    fi; \
    python3 -c "import ultralytics, segment_anything; print('impact deps ok')"
# NOTE: install.py (SAM model download) is deliberately NOT run:
# FaceDetailer with a YOLO bbox detector does not need SAM.
# Add it only if a SAMDetector workflow is actually used.

# Manifest: models + remaining custom nodes download at startup.
COPY manifest.yaml .
ENV MANIFEST=manifest.yaml

COPY warmup_workflow.json .
ENV WARMUP_PROMPT_FILE=warmup_workflow.json

ENV LRU_CACHE_SIZE_GB=40

CMD ["./comfyui-api"]
