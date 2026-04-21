#!/bin/bash

: '
This template aligns reads to the index after trimming the
read to be the same length as tiles in the library.
For more on bowtie alignment, see the options
documented by bowtie.

We report only the best alignment found, and no more.

You may specify the number of allowed mismatches in the config file
or hard-code it (or any other options) here.

Supports both single-end and paired-end reads. When an R2 file is
provided, bowtie is invoked in paired-end mode with -1 / -2 flags.
'

set -euo pipefail

STREAM_FILE_CMD=!{params.fastq_stream_func}
FASTQ_R1=!{respective_replicate_path}
FASTQ_R2=!{r2_path}
INDEX=!{index}/peptide
ALIGN_OUT_FN=!{sample_id}.sam
READ_LENGTH=!{params.read_length}
PEPTIDE_LENGTH=!{params.oligo_tile_length}
CPUS=!{task.cpus}
MM=!{params.n_mismatches}
OP_ARGS="!{params.bowtie_optional_args}"
TRIM5=!{params.trim5}

# After 5'-adapter trimming the effective read length shrinks by TRIM5
EFFECTIVE_READ_LENGTH=$(( READ_LENGTH - TRIM5 ))
if [ ${PEPTIDE_LENGTH} -lt ${EFFECTIVE_READ_LENGTH} ]; then
    let TRIM3=${EFFECTIVE_READ_LENGTH}-${PEPTIDE_LENGTH}
else
    TRIM3=0
fi

echo $OP_ARGS

if [ -f "$FASTQ_R2" ] && [ "$FASTQ_R2" != "NO_R2" ]; then
    # Paired-end alignment
    echo "Running paired-end alignment for !{sample_id}"
    bowtie \
      --trim5 $TRIM5 \
      --trim3 $TRIM3 \
      --threads $CPUS \
      -n $MM \
      -l $PEPTIDE_LENGTH \
      $OP_ARGS \
      -x $INDEX \
      -1 <($STREAM_FILE_CMD $FASTQ_R1) \
      -2 <($STREAM_FILE_CMD $FASTQ_R2) \
      > $ALIGN_OUT_FN
else
    # Single-end alignment (original behaviour)
    $STREAM_FILE_CMD $FASTQ_R1 | bowtie \
      --trim5 $TRIM5 \
      --trim3 $TRIM3 \
      --threads $CPUS \
      -n $MM \
      -l $PEPTIDE_LENGTH \
      $OP_ARGS \
      -x $INDEX - > $ALIGN_OUT_FN
fi
