#!/bin/bash
# generate mdp files, and copy to each subdirectories

### 0. prepare basic parameters

tlist_file="temp_list.csv"

readarray -t tlist < <(awk -F ',' '{
    for (i = 1; i <= NF; i++) {
        data[i] = $i
    }
} END {
    for (i = 1; i <= NF; i++) {
        print data[i]
    }
}' "$tlist_file")

# 副本数
replicas_num=$(awk -F ',' '{
    print NF
}' "$tlist_file")
echo "Totally $replicas_num replicas."

# MD 参数
dt=0.002
nsteps=25000000
replex=500      # 尝试交换频率,500*0.002=1ps

### 1. prepare "sim" directory

rm -rf sim/
mkdir -p sim
cd sim
for i in `seq 0 $((replicas_num-1))`
do
    current_replica=$(printf "sim_%02d" $i)
    mkdir $current_replica
    if [ -e "../em/*.ff" ]; then
        # 如果源文件存在，则复制文件
        cp -r ../em/*.ff $current_replica/
    fi
    src_dir=$(printf "../equil/equil_%02d/eq.gro" $i)
    cp $src_dir $current_replica/
    cp ../em/*.top $current_replica/
    cp ../em/*.itp $current_replica/
	cp ../em/index.ndx $current_replica/
done
echo "Copied equilibrum structure and topology."

### 2. generate mdp files for production

for index in "${!tlist[@]}"
do
    t="${tlist[$index]}"
    echo "Generating mdp file $index: $t K..."
    current_replica=$(printf "sim_%02d" $index)
    cat << __MDP__ > $current_replica/md.mdp
define =
integrator = md
dt         = $dt
nsteps     = $nsteps
energygrps = 
;
nstxout = 0
nstvout = 0
nstfout = 0
nstlog  = 5000
nstenergy = 5000
nstxout-compressed = 5000
compressed-x-grps  = system
;
pbc = xyz
cutoff-scheme = Verlet
coulombtype   = PME
rcoulomb      = 1.0
vdwtype       = cut-off
rvdw          = 1.0
DispCorr      = EnerPres
;
Tcoupl  = V-rescale
tau_t   = 0.1 0.1
tc_grps = Protein_MOL Water_and_ions
ref_t   = $t $t
;
Pcoupl     = parrinello-rahman
pcoupltype = isotropic
tau_p = 2.0
ref_p = 1.0
compressibility = 4.5e-5
;
freezegrps  = 
freezedim   = 
constraints = hbonds
;
gen-vel = no
continuation = yes
__MDP__
done
echo "Generated production simulation mdp files."


### 3. grompp

for i in `seq 0 $((replicas_num-1))`
do
    current_replica=$(printf "sim_%02d" $i)
    cd $current_replica
    gmx_mpi grompp -f md.mdp -c eq.gro -p topol.top -n index.ndx -o md -maxwarn 2 1>log.txt 2>&1
    echo "Generating tpr file $i..."
    cd ..
done
echo "Generated tpr files."

### 4. run simulation (optional)

echo "Running simulation..."
mpirun -np $replicas_num gmx_mpi mdrun -v -multidir sim_* -deffnm md -replex $replex
cd ..
