nextflow.enable.dsl=2

params.input_bam = params.input_bam
params.reference = params.reference
params.outdir = params.outdir

process SAMTOOLS_STATS {
  tag 'test_host_alignment'
  cpus 2
  memory '2 GB'
  time '1 h'
  container 'quay.io/biocontainers/samtools:1.22.1--h96c455f_0'
  publishDir params.outdir, mode: 'copy', overwrite: true

  input:
  path input_bam
  path reference

  output:
  path 'test_host_alignment.stats'
  path 'samtools_stats_summary.tsv'
  path 'command.sh'
  path 'versions.yml'

  script:
  """
  set -euo pipefail
  samtools \\
      stats \\
      --threads 2 \\
      --reference MT192765.1.fa.gz \\
      test.paired_end.bam \\
      > test_host_alignment.stats

  awk -F '\\t' '
    BEGIN {
      print "metric\\tvalue"
      print "sample_id\\ttest"
      print "alignment_file\\ttest.paired_end.bam"
      print "reference_file\\tMT192765.1.fa.gz"
    }
    /^SN\\t/ {
      value = \$3
      sub(/#.*/, "", value)
      gsub(/[[:space:]]+\$/, "", value)
      if (\$2 == "raw total sequences:") print "raw_total_sequences\\t" value
      else if (\$2 == "reads mapped:") print "reads_mapped\\t" value
      else if (\$2 == "reads unmapped:") print "reads_unmapped\\t" value
      else if (\$2 == "reads properly paired:") print "reads_properly_paired\\t" value
      else if (\$2 == "reads paired:") print "reads_paired\\t" value
      else if (\$2 == "total length:") print "total_length\\t" value
      else if (\$2 == "bases mapped:") print "bases_mapped\\t" value
      else if (\$2 == "error rate:") print "error_rate\\t" value
      else if (\$2 == "average length:") print "average_length\\t" value
      else if (\$2 == "maximum length:") print "maximum_length\\t" value
      else if (\$2 == "average quality:") print "average_quality\\t" value
    }
  ' test_host_alignment.stats > samtools_stats_summary.tsv

  cat > command.sh <<'SCRIPT'
#!/usr/bin/env bash
set -euo pipefail
samtools stats --threads 2 --reference MT192765.1.fa.gz test.paired_end.bam > test_host_alignment.stats
SCRIPT
  chmod +x command.sh

  cat <<-END_VERSIONS > versions.yml
  "NFCORE_TAXPROFILER:TAXPROFILER:LONGREAD_HOSTREMOVAL:SAMTOOLS_STATS":
      samtools: \$(samtools version | sed '1!d;s/.* //')
  END_VERSIONS
  """
}

workflow {
  SAMTOOLS_STATS(file(params.input_bam), file(params.reference))
}
