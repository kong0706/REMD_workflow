#!/bin/bash
start=`date +%s`

gmx_mpi editconf -f ./em/complex.gro -o ./em/newbox.gro -bt cubic -d 1.0 -c

gmx_mpi solvate -cp ./em/newbox.gro -cs spc216.gro -p ./em/topol.top -o ./em/solv.gro

gmx_mpi grompp -f ./mdp/ions.mdp -c ./em/solv.gro -p ./em/topol.top -o ./em/ions.tpr -maxwarn 1

echo -e "15" | gmx_mpi genion -s ./em/ions.tpr -o ./em/solv_ions.gro -p ./em/topol.top -pname NA -nname CL -neutral

gmx_mpi grompp -f ./mdp/minim.mdp -c ./em/solv_ions.gro -p ./em/topol.top -o ./em/em.tpr -maxwarn 2

gmx_mpi mdrun -v -deffnm ./em/em

echo -e "1 | 13\nq" | gmx_mpi make_ndx -f ./em/em.gro -o ./em/index.ndx

end=`date +%s`
runtime=$((end-start))
printf "\n"
echo "run01 done, Script ran in $runtime seconds"
