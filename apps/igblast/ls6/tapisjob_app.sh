#
# Tapis app entry script
#
# VDJServer Analysis Portal
# VDJServer Tapis applications
# https://vdjserver.org
#
# Copyright (C) 2022-2024 The University of Texas Southwestern Medical Center
# Author: Scott Christley
# Date: Feb 28, 2022
#

# ----------------------------------------------------------------------------
# modules
module load python3/3.9.7
module load launcher/3.10
module load tacc-apptainer

# we split input files into small files, so need only 1 thread
IGBLASTN_EXE="apptainer exec ${repcalc_image} igblastn -num_threads 1"
#IGBLASTN_EXE="apptainer exec ${repcalc_image} igblastn -num_threads 64"
PYTHON="apptainer exec -e ${repcalc_image} python3"
AIRR_TOOLS="apptainer exec -e ${repcalc_image} airr-tools"
export domain_system=imgt

# bring in common functions
source ./igblast_common.sh

# ----------------------------------------------------------------------------
# Launcher to use multicores on node
export LAUNCHER_WORKDIR=$PWD
export LAUNCHER_LOW_PPN=1
export LAUNCHER_MID_PPN=12
export LAUNCHER_MAX_PPN=20
export LAUNCHER_PPN=1
export LAUNCHER_JOB_FILE=joblist
export LAUNCHER_SCHED=interleaved
export LAUNCHER_BIND=0

# Start
printf "START at $(date)\n\n"

# TODO: how to tell Tapis that the job failed?
export JOB_ERROR=0

# clonal assignment tool currently hard-coded
if [ "$locus" == "TR" ]; then
    export ClonalTool=repcalc
fi
if [ "$locus" == "IG" ]; then
    export ClonalTool=changeo
fi

###########################################################################
# Setup germline
# We only use one germline per job
###########################################################################
srun --ntasks-per-node=1 --nodes=${_tapisNodes} bash copy_germline.sh "$germline_db" /tmp
setup_germline "$germline_db" "$species" "$locus"

initProvenance
print_parameters
print_versions
run_igblast_workflow
if [[ $clonal_assignment -eq 1 ]]; then
    run_assign_clones
else
    check_clone_annotation
fi
compress_and_archive

# End
printf "DONE at $(date)\n\n"

