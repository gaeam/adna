#!/bin/bash
#PBS -l nodes=1:ppn=10
#PBS -q low
#PBS -d ./

/home/kexin_li/qualimap-2.3/qualimap bamqc \
        -bam L0434.ARS1.mapping.sorted.L30MQ30.RG.uniq.bam \
        -outformat PDF:HTML \
        -outdir L0434_qualimap \
        -nt 10 \
        --java-mem-size=20G
echo 'finished'

date
