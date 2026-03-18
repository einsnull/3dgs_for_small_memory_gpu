#!/bin/bash
# build.sh - Build 3DGS Docker image

set -e

# Image name and tag
IMAGE_NAME="pytorch-3dgs:latest"

echo "=== Start building 3DGS Docker image ==="
echo "Image name: ${IMAGE_NAME}"
echo ""

# Build image
docker build -t ${IMAGE_NAME} .

echo ""
echo "=== Build completed ==="
echo ""
echo "Usage examples:"
echo "========================"
echo "1. Interactive run:"
echo "docker run --gpus all -it --rm \\"
echo "  -v \$(pwd)/data:/workspace/data \\"
echo "  -v \$(pwd)/output:/workspace/output \\"
echo "  -e DISPLAY=\$DISPLAY \\"
echo "  -v /tmp/.X11-unix:/tmp/.X11-unix \\"
echo "  ${IMAGE_NAME}"
echo ""
echo "2. Train model:"
echo "docker run --gpus all -it --rm \\"
echo "  -v \$(pwd)/data:/workspace/data \\"
echo "  -v \$(pwd)/output:/workspace/output \\"
echo "  ${IMAGE_NAME} \\"
echo "  python /workspace/gaussian-splatting/train.py -s /workspace/data/your_dataset -m /workspace/output/your_model"
echo ""
echo "3. Use Jupyter:"
echo "docker run --gpus all -it --rm \\"
echo "  -p 8888:8888 \\"
echo "  -v \$(pwd):/workspace \\"
echo "  ${IMAGE_NAME} \\"
echo "  jupyter lab --ip=0.0.0.0 --port=8888 --no-browser --allow-root"
echo "========================"