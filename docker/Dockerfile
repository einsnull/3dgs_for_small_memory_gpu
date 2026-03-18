# Use PyTorch official image as base
FROM pytorch/pytorch:2.5.1-cuda12.4-cudnn9-devel

# Avoid interactive prompts
ENV DEBIAN_FRONTEND=noninteractive
ENV PYTHONUNBUFFERED=1
ENV TZ=Asia/Shanghai

# Set working directory
WORKDIR /workspace

# Install system dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    # Basic tools
    wget \
    git \
    vim \
    curl \
    cmake \
    # OpenCV required system libraries
    libgl1-mesa-glx \
    libglib2.0-0 \
    libsm6 \
    libxext6 \
    libxrender1 \
    libxcb1 \
    libxcb-shm0 \
    # Image format libraries
    libpng16-16 \
    libjpeg-turbo8 \
    libjpeg8 \
    libtiff5 \
    # 3DGS base dependencies
    build-essential \
    libglew-dev \
    libassimp-dev \
    libboost-all-dev \
    libglfw3-dev \
    libglm-dev \
    libxxf86vm-dev \
    libxinerama-dev \
    libxcursor-dev \
    libxi-dev \
    libxrandr-dev \
    mesa-utils \
    xorg-dev \
    # SIBR_viewers additional dependencies
    libgtk-3-dev \
    libopencv-dev \
    libavdevice-dev \
    libavcodec-dev \
    libeigen3-dev \
    libembree-dev \
    && rm -rf /var/lib/apt/lists/*

# Configure pip to use Tsinghua mirror
RUN mkdir -p /root/.pip && \
    echo "[global]\n\
index-url = https://pypi.tuna.tsinghua.edu.cn/simple\n\
trusted-host = pypi.tuna.tsinghua.edu.cn" > /root/.pip/pip.conf

# Set CUDA environment variables
ENV CUDA_HOME=/usr/local/cuda
ENV PATH=${CUDA_HOME}/bin:${PATH}
ENV LD_LIBRARY_PATH=${CUDA_HOME}/lib64:${LD_LIBRARY_PATH}

# Install Python packages
RUN pip install --no-cache-dir \
    opencv-python-headless \
    numpy \
    pandas \
    matplotlib \
    seaborn \
    scikit-learn \
    scipy \
    jupyterlab \
    notebook \
    tensorboard \
    tqdm \
    pillow \
    requests \
    h5py \
    einops \
    timm \
    albumentations \
    plyfile \
    scikit-image \
    mediapy

# Clone 3DGS official repository
RUN git clone --recursive https://github.com/graphdeco-inria/gaussian-splatting.git

# Set CUDA architecture (RTX 2060 SUPER = 7.5)
# Common architectures: RTX 30xx=8.6, RTX 40xx=8.9, A100=8.0
ENV TORCH_CUDA_ARCH_LIST="7.0;7.5;8.0;8.6;8.9;9.0+PTX"

# Verify CUDA environment
RUN nvcc --version && \
    echo "CUDA_HOME: ${CUDA_HOME}" && \
    echo "TORCH_CUDA_ARCH_LIST: ${TORCH_CUDA_ARCH_LIST}"

# Switch diff-gaussian-rasterization to main branch (avoid modified version with antialiasing)
WORKDIR /workspace/gaussian-splatting/submodules/diff-gaussian-rasterization
RUN git checkout main && git submodule update --init --recursive

# Build simple-knn
WORKDIR /workspace/gaussian-splatting/submodules/simple-knn
RUN pip install --no-cache-dir .

# Build diff-gaussian-rasterization (using main branch)
WORKDIR /workspace/gaussian-splatting/submodules/diff-gaussian-rasterization
RUN pip install --no-cache-dir .

# Build fused-ssim
WORKDIR /workspace/gaussian-splatting/submodules/fused-ssim
RUN pip install --no-cache-dir .

# Apply patch: fix gaussian_renderer compatibility with original rasterizer API
RUN sed -i '/antialiasing=pipe.antialiasing/d' /workspace/gaussian-splatting/gaussian_renderer/__init__.py && \
    sed -i 's/rendered_image, radii, depth_image = rasterizer(/rendered_image, radii = rasterizer(/g' /workspace/gaussian-splatting/gaussian_renderer/__init__.py && \
    sed -i '/\"depth\" : depth_image/d' /workspace/gaussian-splatting/gaussian_renderer/__init__.py

# Build SIBR_viewers
WORKDIR /workspace/gaussian-splatting/SIBR_viewers
RUN cmake -Bbuild . -DCMAKE_BUILD_TYPE=Release && \
    cmake --build build -j$(nproc) --target install

# Return to workspace directory
WORKDIR /workspace

# Verify installation
RUN python -c "import torch; print(f'PyTorch {torch.__version__}, CUDA available: {torch.cuda.is_available()}')" && \
    python -c "import cv2; print(f'OpenCV {cv2.__version__}')" && \
    python -c "import plyfile; print('plyfile installed successfully')" && \
    python -c "from diff_gaussian_rasterization import GaussianRasterizationSettings; print('3DGS CUDA extensions installed successfully')" || echo "3DGS CUDA extensions verification failed"

RUN apt-get update && apt-get install -y axel

# Create non-root user
RUN useradd -m -u 1000 pytorch-user && \
    chown -R pytorch-user:pytorch-user /workspace

# Expose Jupyter port
EXPOSE 8888

# Set default command
CMD ["/bin/bash"]