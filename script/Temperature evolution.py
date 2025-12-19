import matplotlib.pyplot as plt
import numpy as np

# 读取文件
data = np.loadtxt("../replica_temp.xvg", comments=['@','#'])  # 忽略头部注释
time = data[:,0]  # 第一列 = 时间
replicas = data[:,1:]  # 剩余列 = 各副本温度

# 选择副本编号（从0开始）
replica_indices = [0, 15]  # 对应文献的 replica 1 和 16

plt.figure(figsize=(8,4))
for idx in replica_indices:
    plt.plot(time, replicas[:, idx], label=f"Replica {idx+1}")

plt.xlabel("Time (ns)")
plt.ylabel("Temperature (K)")
plt.title("Temperature Exchanges for Selected Replicas")
plt.legend()
plt.tight_layout()
plt.show()
