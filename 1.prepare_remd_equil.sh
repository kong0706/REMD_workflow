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
nsteps=100000

### 1. prepare "equil" directory

rm -rf equil/
mkdir -p equil
cd equil
for i in `seq 0 $((replicas_num-1))`
do
    current_replica=$(printf "equil_%02d" $i)
    mkdir $current_replica
    if [ -e "../em/*.ff" ]; then
        # 如果源文件存在，则复制文件
        cp -r ../em/*.ff $current_replica/
    fi
    cp ../em/em.gro $current_replica/
    cp ../em/*.top $current_replica/
    cp ../em/*.itp $current_replica/
	cp ../em/index.ndx $current_replica/
done
echo "Copied em structure and topology."

### 2. generate mdp files for equilibrium
for index in "${!tlist[@]}"
do
    t="${tlist[$index]}"
    echo "Generating mdp file $index: $t K..."
    current_replica=$(printf "equil_%02d" $index)
    cat << __MDP__ > $current_replica/eq.mdp
define = -DPOSRES
integrator = md
dt         = $dt
nsteps     = $nsteps
energygrps = 
;
nstxout = 0
nstvout = 0
nstfout = 0
nstlog  = 5000
nstenergy = 1000
nstxout-compressed = 1000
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
Pcoupl     = Berendsen
pcoupltype = isotropic
tau_p = 2.0
ref_p = 1.0
compressibility = 4.5e-5
refcoord_scaling = com
;
freezegrps  = 
freezedim   = 
constraints = hbonds
;
gen-vel = yes
__MDP__
done
echo "Generated equilibrium mdp files."


### 3. grompp

for i in `seq 0 $((replicas_num-1))`
do
    current_replica=$(printf "equil_%02d" $i)
    cd $current_replica
    gmx_mpi grompp -f eq.mdp -c em.gro -r em.gro -p topol.top -o eq -n index.ndx -maxwarn 2 1>log.txt 2>&1
    echo "Generating tpr file $i..."
    cd ..
done
echo "Generated tpr files."

### 4. run equilibrium (optional)

echo "Running equlibrium..."
for i in $(seq 0 $((replicas_num-1)))
do
    cd equil_$(printf "%02d" $i)
    gmx_mpi mdrun -v -deffnm eq
    cd ..
done
