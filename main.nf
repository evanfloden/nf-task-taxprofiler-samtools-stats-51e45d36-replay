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

  python3 - <<'PY'
from pathlib import Path
wanted = {
    "raw total sequences:": "raw_total_sequences",
    "reads mapped:": "reads_mapped",
    "reads unmapped:": "reads_unmapped",
    "reads properly paired:": "reads_properly_paired",
    "reads paired:": "reads_paired",
    "total length:": "total_length",
    "bases mapped:": "bases_mapped",
    "error rate:": "error_rate",
    "average length:": "average_length",
    "maximum length:": "maximum_length",
    "average quality:": "average_quality",
}
values = {}
for line in Path("test_host_alignment.stats").read_text(encoding="utf-8", errors="replace").splitlines():
    if not line.startswith("SN\\t"):
        continue
    fields = line.split("\\t")
    if len(fields) >= 3 and fields[1] in wanted:
        values[wanted[fields[1]]] = fields[2].split("#", 1)[0].strip()
rows = [("sample_id", "test"), ("alignment_file", "test.paired_end.bam"), ("reference_file", "MT192765.1.fa.gz")]
for name in wanted.values():
    rows.append((name, values.get(name, "")))
Path("samtools_stats_summary.tsv").write_text(
    "metric\\tvalue\\n" + "\\n".join(f"{key}\\t{value}" for key, value in rows) + "\\n",
    encoding="utf-8",
)
PY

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
