#!/bin/bash
# start_docker.sh - Start a new 3DGS Docker container (creates container only, does not enter)

set -e

# Configuration
IMAGE_NAME="pytorch-3dgs:latest"
CONTAINER_NAME="3dgs_container"
WORKSPACE_DIR="$(pwd)/workspace"
DATA_DIR="$(pwd)/data"
OUTPUT_DIR="$(pwd)/output"
STORAGE_DIR="/storage"  # Host storage directory

# Color output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Print colored messages
print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Check if Docker is installed
check_docker() {
    if ! command -v docker &> /dev/null; then
        print_error "Docker is not installed, please install Docker first"
        exit 1
    fi
}

# Check NVIDIA Docker runtime
check_nvidia_docker() {
    if ! docker info | grep -q "Runtimes:.*nvidia"; then
        print_warning "NVIDIA Docker runtime not detected"
        print_warning "If using GPU, please install nvidia-docker2"
        echo ""
        echo "Installation:"
        echo "  Ubuntu/Debian:"
        echo "    sudo apt-get install nvidia-docker2"
        echo "    sudo systemctl restart docker"
        echo ""
        USE_GPU="false"
    else
        USE_GPU="true"
    fi
}

# Check X11 permissions
check_x11() {
    if [ "$DISPLAY" = "" ]; then
        print_warning "DISPLAY environment variable not set, GUI may not work"
        print_warning "If using SSH, ensure X11 forwarding is enabled"
    else
        # Check X11 connection
        if ! xdpyinfo &> /dev/null; then
            print_warning "Cannot connect to X server, GUI may not work"
            print_warning "If local, ensure xhost +local:docker has been run"
        else
            # Allow Docker to connect to X server
            xhost +local:docker &> /dev/null
            print_success "X11 permissions set"
        fi
    fi
}

# Create necessary directories
create_directories() {
    mkdir -p "$WORKSPACE_DIR" "$DATA_DIR" "$OUTPUT_DIR"
    print_success "Working directories created:"
    echo "  - Workspace: $WORKSPACE_DIR"
    echo "  - Data: $DATA_DIR"
    echo "  - Output: $OUTPUT_DIR"
    
    # Check storage directory
    if [ -d "$STORAGE_DIR" ]; then
        print_success "Storage directory exists: $STORAGE_DIR"
    else
        print_warning "Storage directory does not exist: $STORAGE_DIR"
        print_warning "Mount point will be created in container, but host directory does not exist"
    fi
}


# Check if container already exists
check_existing_container() {
    # Check if container exists (running or stopped)
    if docker ps -a --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
        # Check if container is running
        if docker ps --format '{{.Names}}' | grep -q "^${CONTAINER_NAME}$"; then
            print_info "Container '$CONTAINER_NAME' is already running"
            print_info "Use ./into_docker.sh to enter"
            exit 0
        else
            # Container exists but is stopped
            print_warning "Container '$CONTAINER_NAME' exists but is stopped"
            print_info "Starting container..."
            docker start "$CONTAINER_NAME"
            print_success "Container started"
            print_info "Use ./into_docker.sh to enter"
            exit 0
        fi
    fi
}


# Check if image exists
check_image() {
    if ! docker image inspect "$IMAGE_NAME" &> /dev/null; then
        print_error "Image '$IMAGE_NAME' does not exist"
        print_info "Please build the image first:"
        echo "  docker build -t $IMAGE_NAME ."
        echo "  or run ./build.sh"
        exit 1
    fi
}

# Start container in detached mode
start_container() {
    print_info "Starting new 3DGS Docker container in detached mode..."
    
    # Base Docker run parameters (detached mode)
    DOCKER_RUN_CMD="docker run -itd"
    
    # Container name
    DOCKER_RUN_CMD="$DOCKER_RUN_CMD --name $CONTAINER_NAME"
    
    # GPU support
    if [ "$USE_GPU" = "true" ]; then
        DOCKER_RUN_CMD="$DOCKER_RUN_CMD --gpus all"
        print_info "GPU support enabled"
    fi
    
    # GUI support
    DOCKER_RUN_CMD="$DOCKER_RUN_CMD \
        -e DISPLAY=$DISPLAY \
        -e QT_X11_NO_MITSHM=1 \
        -v /tmp/.X11-unix:/tmp/.X11-unix:rw"
    
    # Shared memory (3DGS requires large shared memory)
    DOCKER_RUN_CMD="$DOCKER_RUN_CMD --shm-size=16gb"
    
    # Volume mounts - including /storage
    DOCKER_RUN_CMD="$DOCKER_RUN_CMD \
        -v $DATA_DIR:/workspace/data \
        -v $OUTPUT_DIR:/workspace/output \
        -v $STORAGE_DIR:$STORAGE_DIR"  # Mount /storage
    
    # Optional: mount additional directories
    if [ -d "$(pwd)/config" ]; then
        DOCKER_RUN_CMD="$DOCKER_RUN_CMD -v $(pwd)/config:/workspace/config"
    fi
    
    # Network settings (for Jupyter)
    DOCKER_RUN_CMD="$DOCKER_RUN_CMD -p 8888:8888 -p 6006:6006"
    
    # Environment variables
    DOCKER_RUN_CMD="$DOCKER_RUN_CMD \
        -e PYTHONUNBUFFERED=1 \
        -e CUDA_VISIBLE_DEVICES=0"
    
    # Add image name
    DOCKER_RUN_CMD="$DOCKER_RUN_CMD $IMAGE_NAME /bin/bash"
    
    # Print startup info
    echo ""
    print_info "Start command:"
    echo "$DOCKER_RUN_CMD"
    echo ""
    print_info "Container configuration:"
    echo "  - Container name: $CONTAINER_NAME"
    echo "  - Image name: $IMAGE_NAME"
    echo "  - GPU support: $USE_GPU"
    echo "  - Shared memory: 16GB"
    echo "  - Port mapping: 8888 (Jupyter), 6006 (TensorBoard)"
    echo ""
    print_info "Directory mounts:"
    echo "  - Workspace: $WORKSPACE_DIR -> /workspace"
    echo "  - Data: $DATA_DIR -> /workspace/data"
    echo "  - Output: $OUTPUT_DIR -> /workspace/output"
    echo "  - Storage: $STORAGE_DIR -> $STORAGE_DIR"
    echo ""
    
    # Execute start command
    eval "$DOCKER_RUN_CMD"
    
    echo ""
    print_success "Container '$CONTAINER_NAME' started in background"
    echo ""
    print_info "To enter the container, run:"
    echo "  ./into_docker.sh"
    echo ""
    print_info "To view container status:"
    echo "  docker ps"
    echo ""
    print_info "To view container logs:"
    echo "  docker logs $CONTAINER_NAME"
    echo ""
}

# Main function
main() {
    echo "========================================="
    echo "   3DGS Docker Container Start Script"
    echo "   (Creates container only, does not enter)"
    echo "========================================="
    echo ""
    
    check_docker
    check_nvidia_docker
    check_x11
    create_directories
    check_image
    check_existing_container
    
    # If not exited, start new container
    start_container
}

# Run main function
main