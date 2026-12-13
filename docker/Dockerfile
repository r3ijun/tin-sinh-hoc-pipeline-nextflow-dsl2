# syntax=docker/dockerfile:1
# Reproducible Bioinformatics Runner Image for Germline Variant Calling Pipeline (Nextflow DSL2)
# Pins exact software versions via Micromamba (conda-forge + bioconda) for cross-OS reproducibility.

FROM mambaorg/micromamba:1.5.10

USER root
RUN apt-get update && apt-get install -y --no-install-recommends \
        bash \
        coreutils \
        curl \
        ca-certificates \
        procps \
        gzip \
        tar \
        git \
    && rm -rf /var/lib/apt/lists/*

USER $MAMBA_USER

RUN micromamba install -y -n base -c conda-forge -c bioconda \
        openjdk=17 \
        python=3.11 \
        pyyaml=6.0.2 \
        nextflow=24.10.4 \
        fastqc=0.12.1 \
        fastp=0.23.4 \
        bwa=0.7.18 \
        samtools=1.20 \
        htslib=1.20 \
        bcftools=1.20 \
        gatk4=4.5.0.0 \
        snpeff=5.2 \
        multiqc=1.25.1 \
        rtg-tools=3.12.1 \
        graphviz \
    && micromamba clean --all --yes

ENV PATH="/opt/conda/bin:${PATH}" \
    NXF_HOME="/tmp/.nextflow" \
    NXF_DISABLE_CHECK_LATEST="true" \
    LC_ALL="C.UTF-8" \
    LANG="C.UTF-8"

WORKDIR /workspace

ENTRYPOINT ["/usr/local/bin/_entrypoint.sh"]
CMD ["bash"]
