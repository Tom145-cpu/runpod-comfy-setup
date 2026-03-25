#!/bin/bash

set -e  # stop on error (important!)

echo "🚀 Starting LTX2 ComfyUI Setup..."

cd /workspace

apt update && apt install -y git wget aria2 rclone

# Clone ComfyUI
if [ ! -d "ComfyUI" ]; then
    git clone https://github.com/comfyanonymous/ComfyUI.git
fi

cd ComfyUI
git pull
pip install -r requirements.txt

# Create folders
mkdir -p models/checkpoints models/loras models/vae models/vae_approx models/text_encoders models/clip models/upscale_models output

# Setup rclone (Dropbox)
mkdir -p ~/.config/rclone
cat <<EOF > ~/.config/rclone/rclone.conf
[dropbox]
type = dropbox
token = ${sl.u.AGaCN1aQVtA-cOjNTooNDBkck84W7Var1fqmWpjMkKQejhvFCQMxIXp9JeViAZz4quqzBtNF3EUMh07aXnmoUwozjp4gwIwW3O9HPiYciqzBUUDAqFf_-2ogBaj24hzNLwvW3IEpVsWvMJTfDmcdZ12OV7kSCoCMETFuHJLIa47o8nFUlZ96VuJQ8vPtR-TYhn4iReOUiEIfgfjPb0JgSBTzMYf3MOVNHTHZgiiGRxq9IN2zRTfoAR1nVuvCJX9Kn2xdo5yW7wlVGaX3wTjLiJrhf9JC8uyMFuB1WEB7-n2krpl7uSBwqHdcvoWGdv9Y0rRfZM4eVvAfhiz_57XEhXRltzEoBaf2466LgnLmG-hBXSXoJ6VEfDzUTZNrlb4X_KeYtxAPdmanT5oonsKSeYSHub0K92WMwKyQA2WNoOwx38Tuz9Nyb7PwDKAO5VYBFX3wV77Ka9JMQE4aYXeE7fNZvRKlS0vJfBJAuNAEucRbVWrvWz-hv-E3IVxQsOxjSD8x6xT_dHhvMDLlMvOl-rLpYsuC4ejF5OxIHX_5_AOvBk4RIY1X_3KiktXUMPUFforEjtnT1hMygw4_-1izpBQGph5aUd7-vwjSCDC9apQ5HUVUjKrbxpx7HouY1WcNGhK8hCSjloDSZTynBKtYNFe-6Vc-z_rcdyybCKgtsbwx2m4cQY-caZ-R7we7Z3y-yVGIh9x5ZVcj9FhM3b5rn3tmJXHCYp4swtWwLC40nKv9w8zAHgGUvUXYFSYiabbwC71mbo5LbKJBidTuw_ly6rYsUHs7cwOziL7G5ZucjKSS26h1p-X5vEXLOmtP8GaxGE1pwKk4913eG026lUdRRDh-AvWKZm8dULzPzOGaRtYlihEgbBgnjc1rT0536i6AtiU5DHEedW5qEMFDrMfu4VtPvXh2D3ERAvST5BVcPfSv3NO9v1MycXJ8qmCd73rg1y0lYz5dEprq8dW33gmHuj-3NsNi4nrC6yvlktzzr9wsfwTpaDkbLUEEtFgQmAR_9WjSSVRM70ZhcKI83xQd9lNAB8W7R44IpOiFemla-vrEwN5CwVUN7Sy_Ld9G-P6IctXiCU2OXx__zwkmj-wpXdYJqxO7dgyAMqwTJ9_UlFugdJ0GlG8EmtHXZ3xPyItcproIwIk6tIPsRdSl9CcLgDmcEdgGntEc4rFpDfm7gdrs0OEBlaCT9x9ppN8ANrtdjSbWW2xdacXTeZDlUMinpt2D75ITSwYJv5jyBZkmMB8P5N2LMKmdDAn2zbRjw4FE-hk}
EOF

# Background sync (every 5 min)
sync_to_dropbox () {
    while true; do
        echo "☁️ Syncing outputs to Dropbox..."
        rclone copy /workspace/ComfyUI/output dropbox:ComfyUI/Output --ignore-existing
        sleep 300
    done
}
sync_to_dropbox &

# Pull workflows once
rclone copy dropbox:ComfyUI/Workflows /workspace/ComfyUI/user/default/workflows --ignore-existing || true

# Download helper
download () {
    FILE=$1
    URL=$2

    if [ ! -f "$FILE" ]; then
        echo "⬇️ Downloading $(basename "$FILE")"
        aria2c -x 16 -s 16 -k 1M -d $(dirname "$FILE") -o $(basename "$FILE") "$URL"
    else
        echo "✅ Exists: $(basename "$FILE")"
    fi
}

# MODELS
download models/checkpoints/MelBandRoFormer_fp32.safetensors https://huggingface.co/Kijai/MelBandRoFormer_comfy/resolve/main/MelBandRoformer_fp32.safetensors
download models/checkpoints/LTX-2-Q6_K.gguf https://huggingface.co/QuantStack/LTX-2-GGUF/resolve/main/LTX-2-dev/LTX-2-dev-Q6_K.gguf

# VAE
download models/vae/LTX2_video_vae_bf16.safetensors https://huggingface.co/Kijai/LTXV2_comfy/resolve/main/VAE/LTX2_video_vae_bf16.safetensors
download models/vae/LTX2_audio_vae_bf16.safetensors https://huggingface.co/Kijai/LTXV2_comfy/resolve/main/VAE/LTX2_audio_vae_bf16.safetensors

# VAE approx
download models/vae_approx/taeltx_2.safetensors https://huggingface.co/Kijai/LTXV2_comfy/resolve/main/VAE/taeltx_2.safetensors

# Text encoder
download models/text_encoders/gemma_3_12B_it_fp4_mixed.safetensors https://huggingface.co/Comfy-Org/ltx-2/resolve/main/split_files/text_encoders/gemma_3_12B_it_fp4_mixed.safetensors

# LoRAs
download models/loras/ltx2_distilled.safetensors https://huggingface.co/Kijai/LTXV2_comfy/resolve/main/loras/ltx-2-19b-distilled-lora-resized_dynamic_fro095_avg_rank_242_bf16.safetensors
download models/loras/ltx2_detailer.safetensors https://huggingface.co/Lightricks/LTX-2-19b-IC-LoRA-Detailer/resolve/main/ltx-2-19b-ic-lora-detailer.safetensors
download models/loras/ltx2_camera_control.safetensors https://huggingface.co/Lightricks/LTX-2-19b-LoRA-Camera-Control-Static/resolve/main/ltx-2-19b-lora-camera-control-static.safetensors

# CLIP
download models/clip/ltx2_connector.safetensors https://huggingface.co/Kijai/LTXV2_comfy/resolve/main/text_encoders/ltx-2-19b-embeddings_connector_dev_bf16.safetensors

# Upscaler
download models/upscale_models/ltx2_upscaler_x2.safetensors https://huggingface.co/Lightricks/LTX-2/resolve/main/ltx-2-spatial-upscaler-x2-1.0.safetensors

# Custom nodes
cd custom_nodes
if [ ! -d "ComfyUI-Manager" ]; then
    git clone https://github.com/ltdrdata/ComfyUI-Manager.git
else
    cd ComfyUI-Manager && git pull && cd ..
fi
cd ..

# Start ComfyUI
echo "🎬 Launching ComfyUI..."
python main.py --listen 0.0.0.0 --port 8188