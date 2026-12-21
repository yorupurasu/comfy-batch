# comfy-batch — SaladCloud ComfyUI batch image

Custom image for the SaladCloud container group `comfy-batch`
(Organization `plus-studio`, RTX 3090 Low, 1 replica, $0.127/hr).

Base: official `ghcr.io/saladtechnologies/comfyui-api` image.
Models and custom nodes are NOT baked in; `manifest.yaml` downloads
them at container startup:

- Checkpoint: WAI-illustrious-SDXL v17.0
  (`waiIllustriousSDXL_v170.safetensors`, same as Drive's MOSS stack)
- Custom node: comfyui-impact-pack (Face Detailer)

## Build

Push to `main` (or run the workflow manually). GitHub Actions builds
and pushes:

- `ghcr.io/<owner>/comfy-batch:latest`

After the first push, set the package visibility to **public**
(GitHub → Packages → comfy-batch → Package settings) so SaladCloud
nodes can pull it without credentials. The image contains no secrets
and no model weights.

## Deploy on SaladCloud

Container group settings (already configured in the Portal):

- Image: `ghcr.io/<owner>/comfy-batch:latest`
- GPU: RTX 3090 (24 GB), Priority: Low
- Replicas: 1
- 4 vCPU / 38 GB RAM / 50 GB storage
- Autostart: OFF (start/stop is managed per batch session)

## Operating rules

- 1 replica fixed. Never scale up without a budget check.
- Idle 10 minutes → stop the group. A forgotten replica costs
  ~$3.05/day.
- Outputs are collected immediately after generation; container
  storage is ephemeral and nodes can be interrupted.
