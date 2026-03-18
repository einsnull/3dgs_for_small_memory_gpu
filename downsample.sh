# 安装必要的库
pip install open3d scipy

# 创建降采样脚本
cat > /workspace/downsample_and_train.py << 'EOF'
#!/usr/bin/env python
import open3d as o3d
import numpy as np
import os
import sys
import subprocess

def downsample_pointcloud(ply_path, target_points=20000):
    """降采样点云并保存"""
    print(f"加载点云: {ply_path}")
    pcd = o3d.io.read_point_cloud(ply_path)
    print(f"原始点数: {len(pcd.points)}")
    
    if len(pcd.points) <= target_points:
        print("点数已经足够少，无需降采样")
        return ply_path
    
    # 体素降采样
    voxel_size = np.power(len(pcd.points) / target_points, 1/3) * 0.01
    pcd_down = pcd.voxel_down_sample(voxel_size)
    print(f"体素降采样后: {len(pcd_down.points)}")
    
    # 如果还是太多，随机采样
    if len(pcd_down.points) > target_points:
        indices = np.random.choice(len(pcd_down.points), target_points, replace=False)
        pcd_down = pcd_down.select_by_index(indices)
        print(f"随机采样后: {len(pcd_down.points)}")
    
    # 保存到临时文件
    temp_ply = ply_path.replace('.ply', '_downsampled.ply')
    o3d.io.write_point_cloud(temp_ply, pcd_down)
    print(f"降采样点云已保存: {temp_ply}")
    
    return temp_ply

def main():
    data_path = "/workspace/data/tandt/truck"
    output_path = "/workspace/output/truck_model_downsampled"
    
    # 找到点云文件
    ply_path = os.path.join(data_path, "sparse/0/points3D.ply")
    if not os.path.exists(ply_path):
        print(f"点云文件不存在: {ply_path}")
        sys.exit(1)
    
    # 降采样点云
    downsampled_ply = downsample_pointcloud(ply_path, 15000)
    
    # 备份原文件
    os.rename(ply_path, ply_path + ".original")
    
    # 链接降采样后的文件
    os.symlink(downsampled_ply, ply_path)
    
    # 运行训练
    cmd = [
        "python", "/workspace/gaussian-splatting/train.py",
        "-s", data_path,
        "-m", output_path,
        "--data_device", "cpu",
        "--resolution", "4",
        "--iterations", "15000",
        "--sh_degree", "1",
        "--eval"
    ]
    
    print("运行命令:", " ".join(cmd))
    subprocess.run(cmd)
    
    # 恢复原文件
    os.remove(ply_path)
    os.rename(ply_path + ".original", ply_path)

if __name__ == "__main__":
    main()
EOF

# 运行
python /workspace/downsample_and_train.py
