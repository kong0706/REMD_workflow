#!/bin/bash
# generate mdp files, and copy to each subdirectories

### 0. prepare basic parameters

tlist_file="temp_list.csv"

# 副本数
replicas_num=$(awk -F ',' '{
    print NF
}' "$tlist_file")
echo "Totally $replicas_num replicas."

# MD 参数
if [ $# -eq 1 ]
then
    end_time=$1     # 最终时间(ns)
else
    end_time=20     # 最终时间(ns)
fi
replex=500          # 尝试交换频率

echo "Extended tpr to end at $end_time ns."

cd sim
for i in `seq 0 $((replicas_num-1))`
do
    current_replica=$(printf "sim_%02d" $i)
    cd $current_replica
    gmx_mpi convert-tpr -s md.tpr -o md.tpr -extend $(($end_time * 1000)) 1>log.txt 2>&1
    echo "Extending tpr file $i..."
    cd ..
done
echo "Extended tpr files."

### 4. run simulation (optional)

echo "Running simulation..."
mpirun -np $replicas_num gmx_mpi mdrun -v -multidir sim_* -deffnm md -cpi md.cpt -replex $replex
cd ..
