FROM ghcr.io/saladtechnologies/comfyui-api:comfy0.7.0-api1.16.1-torch2.8.0-cuda12.8-runtime

ENV UV_HTTP_TIMEOUT=300 PIP_DEFAULT_TIMEOUT=300 NO_COLOR=1

# Bake Impact Pack + Subpack + IP-Adapter into the image so startup
# does not install custom nodes (that timed out / took ~5 min).
RUN set -eux; \
    apt-get update; \
    apt-get install -y --no-install-recommends libgl1 libglib2.0-0; \
    rm -rf /var/lib/apt/lists/*; \
    ls /opt/ComfyUI; \
    which python3; python3 --version; \
    python3 -c "import torch; print(torch.__version__)"; \
    git clone --depth 1 https://github.com/ltdrdata/ComfyUI-Impact-Pack \
      /opt/ComfyUI/custom_nodes/ComfyUI-Impact-Pack; \
    git clone --depth 1 https://github.com/ltdrdata/ComfyUI-Impact-Subpack \
      /opt/ComfyUI/custom_nodes/ComfyUI-Impact-Subpack; \
    git clone --depth 1 https://github.com/cubiq/ComfyUI_IPAdapter_plus \
      /opt/ComfyUI/custom_nodes/ComfyUI_IPAdapter_plus; \
    python3 -m pip install --no-cache-dir \
      -r /opt/ComfyUI/custom_nodes/ComfyUI-Impact-Pack/requirements.txt \
      -r /opt/ComfyUI/custom_nodes/ComfyUI-Impact-Subpack/requirements.txt; \
    python3 -c "import ultralytics, segment_anything, cv2; print('impact deps ok')"; \
    ls /opt/ComfyUI/custom_nodes

# Bake models into the image. Startup manifest downloads via the hf CLI
# crash comfyui-api 1.16.1 (ENOENT parsing 'Downloaded path' output,
# observed 2026-12-27), so no model is fetched at startup.
RUN set -eux; \
    mkdir -p /opt/ComfyUI/models/checkpoints \
             /opt/ComfyUI/models/ipadapter \
             /opt/ComfyUI/models/clip_vision \
             /opt/ComfyUI/models/ultralytics/bbox; \
    curl -fL --retry 3 -o /opt/ComfyUI/models/checkpoints/waiIllustriousSDXL_v170.safetensors \
      https://huggingface.co/fenyadim/waiIllustriousSDXL_v170/resolve/main/waiIllustriousSDXL_v170.safetensors; \
    curl -fL --retry 3 -o /opt/ComfyUI/models/ipadapter/ip-adapter-plus-face_sdxl_vit-h.safetensors \
      https://huggingface.co/h94/IP-Adapter/resolve/main/sdxl_models/ip-adapter-plus-face_sdxl_vit-h.safetensors; \
    curl -fL --retry 3 -o /opt/ComfyUI/models/clip_vision/CLIP-ViT-H-14-laion2B-s32B-b79K.safetensors \
      https://huggingface.co/h94/IP-Adapter/resolve/main/models/image_encoder/model.safetensors; \
    curl -fL --retry 3 -o /opt/ComfyUI/models/ultralytics/bbox/face_yolov8m.pt \
      https://huggingface.co/Bingsu/adetailer/resolve/main/face_yolov8m.pt; \
    ls -lh /opt/ComfyUI/models/checkpoints /opt/ComfyUI/models/ipadapter \
           /opt/ComfyUI/models/clip_vision /opt/ComfyUI/models/ultralytics/bbox; \
    test $(stat -c%s /opt/ComfyUI/models/checkpoints/waiIllustriousSDXL_v170.safetensors) -gt 6000000000; \
    test $(stat -c%s /opt/ComfyUI/models/ipadapter/ip-adapter-plus-face_sdxl_vit-h.safetensors) -gt 800000000; \
    test $(stat -c%s /opt/ComfyUI/models/clip_vision/CLIP-ViT-H-14-laion2B-s32B-b79K.safetensors) -gt 2400000000; \
    test $(stat -c%s /opt/ComfyUI/models/ultralytics/bbox/face_yolov8m.pt) -gt 50000000; \
    echo "models baked ok"

COPY manifest.yaml .
ENV MANIFEST=manifest.yaml
COPY warmup_workflow.json .
ENV WARMUP_PROMPT_FILE=warmup_workflow.json
ENV LRU_CACHE_SIZE_GB=40

CMD ["./comfyui-api"]
