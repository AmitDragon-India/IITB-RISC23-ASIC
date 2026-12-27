# Environment Setup and Reproducibility

## 1. Supported Reference Environment

The reference implementation was executed in a
Linux environment using Ubuntu under WSL, Docker,
OSS CAD Suite and the SKY130A PDK.

The reference automated run completed on
27 December 2026 in 7,567 seconds.

Actual runtime depends on CPU resources, memory,
storage performance and verification parallelism.

## 2. Host Tools

The golden flow was validated using the following tools:

| Tool | Reference version |
|---|---|
| OSS CAD Suite | 2026-12-26 |
| Yosys | 0.72+120, commit 792a22c39 |
| EQY | 0.72 |
| SymbiYosys | 0.72 |
| Verilator | 5.055 development build |
| Icarus Verilog | 14.0 development build |
| Docker | Required |
| Python | Python 3 |
| C++ compiler | g++ |
| Build tool | make |

The host also requires standard Linux shell utilities,
including timeout and sha256sum.

Use matching tool versions wherever exact reproduction
of the reference outputs is required.

## 3. Pinned Docker Environments

Two different OpenROAD environments are used.

### Legacy OpenLane environment

Used for synthesis, physical implementation, compatible
database conversion and final physical signoff.

```text
efabless/openlane@sha256:735dcc4c1fe41a44d81b1477f79e480914ada7c201e42716f181e9fa26c5292b
```

| Component | Version |
|---|---|
| Original image tag | 2023.07.19-1 |
| OpenLane commit | 30ee1388932eb55a89ad84ee43997bfe3a386421 |
| Yosys | 0.30+48 |
| OpenROAD commit | 41a51eaf4ca2171c92ff38afb91eb37bbd3f36da |

### Newer OpenROAD environment

Used for targeted post-route antenna ECO.

```text
openroad/orfs@sha256:a7ac731b1d8e048e3230215d7f55333cd0cc987d89e9b94ac62c8c00243508e9
```

OpenROAD version:

```text
26Q4-4490-g51b519df38
```

Image digests are pinned to avoid silently changing
the implementation tool versions.

To obtain the images, if the pinned digests are
available from their registries:

```bash
docker pull \
  efabless/openlane@sha256:735dcc4c1fe41a44d81b1477f79e480914ada7c201e42716f181e9fa26c5292b

docker pull \
  openroad/orfs@sha256:a7ac731b1d8e048e3230215d7f55333cd0cc987d89e9b94ac62c8c00243508e9
```

The reference run used locally available images
with these exact digests.

## 4. SKY130 PDK

| Parameter | Reference configuration |
|---|---|
| PDK | sky130A |
| Standard-cell library | sky130_fd_sc_hd |
| PDK version | 78b7bc32ddb4b6f14f76883c2e2dc5b5de9d1cbc |

Install or obtain the specified PDK revision.

The standard-cell TT Liberty file used for formal
verification is:

```text
sky130A/libs.ref/sky130_fd_sc_hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
```

Reference SHA-256:

```text
e66aab4e0a3eef8d0b13eb5b75aaadb725ba78b032203342eb1e419a2c111baf
```

Set PDK_ROOT to the parent directory containing sky130A:

```bash
export PDK_ROOT=/path/to/pdks

test -d "$PDK_ROOT/sky130A"
```

## 5. OSS CAD Suite Configuration

Configure the reference OSS CAD Suite installation.

For example, if OSS_CAD_SUITE points to its installed
directory containing bin/:

```bash
export OSS_CAD_SUITE=/path/to/oss-cad-suite

export PATH="$OSS_CAD_SUITE/bin:$PATH"

unset VERILATOR_ROOT

yosys -V
eqy --version
sby --version
verilator --version
```

An inconsistent VERILATOR_ROOT from another
installation can cause simulation-tool failures.

## 6. SRAM Dependencies

The flow requires the exact historical SRAM views
used by the reference implementation.

Required inputs include:

- Historical SRAM GDS.
- Historical SRAM LEF.
- Historical SRAM MAGLEF.
- Corrected SRAM TT Liberty.
- SRAM behavioral simulation model.
- SRAM synthesis black-box declaration.

The current SRAM views from another PDK revision
must not be silently substituted.

The reference historical SRAM GDS has SHA-256:

```text
07b50e5a22af20187e52c7bdf558a34a072da1ec38c739d7cf005cbe5555386d
```

The behavioral SRAM model has SHA-256:

```text
f9240f6c923c1f53e8192014f088e790aeb7254331689c5c57ada5f6541ec3a7
```

## 7. Input Validation

From the repository root:

```bash
sha256sum -c \
    verification/golden_v5/design_inputs.sha256

./scripts/00_check_environment.sh
```

The environment checker validates:

- Required host executables.
- Tool version availability.
- Docker image availability.
- PDK availability.
- Required project input files.
- Available storage.

## 8. Running the Complete Flow

```bash
export JOBS=4
export LEC_JOBS=4

./run_flow.sh reproduction_v1
```

Main generated output directories:

```text
openlane/risc23_soc/runs/reproduction_v1/
openlane/risc23_soc/runs/reproduction_v1_synth/
openlane/risc23_soc/runs/reproduction_v1_signoff/
results/
```

Existing run tags are not overwritten.

The flow generates intermediate implementation data
and formal proof artifacts. Several gigabytes of free
storage are required.

Allow sufficient space for the Docker images and PDK
in addition to generated run data.

## 9. Final Artifact Locations

```text
openlane/risc23_soc/runs/<TAG>_signoff/results/
├── routing/
│   ├── risc23_soc.def
│   ├── risc23_soc.odb
│   └── risc23_soc.nl.v
└── signoff/
    └── risc23_soc.gds
```

The consolidated verification summary is generated at:

```text
results/summary/<TAG>.json
```

The full flow log is generated at:

```text
results/logs/<TAG>_complete_flow.log
```

## 10. Reproduction Audit

Golden V4 and Golden V5 were compared after
successful implementation and verification.

| Artifact | Comparison result |
|---|---|
| Synthesis Verilog | Byte identical |
| Eight RTLIL checkpoints | Byte identical |
| Final gate-level netlist | Byte identical |
| Final physical DEF | Byte identical |
| Final OpenDB database | Byte identical |
| Post-route timing | Identical reported values |
| Verification results | Identical |
| GDSII | Identical after timestamp normalization |

### Reference Output Checksums

Synthesis netlist:

```text
86604589f13308a47e59aefec4ce174d20bbff9b8d79593113a2f999fbbb3ace
```

Final netlist:

```text
d0bb2db1daad14835ed57520ef926736fe353656ce7cf44c9f047702bd9e266c
```

Final DEF:

```text
0262b40c3ba399bb00f9d4fa1b92d560671aebd9e3ce211b8dd026a03e449764
```

Final OpenDB database:

```text
a0de14cc35761669b95b5c969e51efa31c2060eb24e21322fc4dc9b75a2f9890
```

Timestamp-normalized GDSII:

```text
7665c7869432c799f4e8c2b484db46beefa40608c27befc14b4a0e63f328c2f9
```

The GDSII comparison covered 2,496,047 records,
including 303 library and structure timestamp records.

Only timestamp payloads were ignored.

The normalized GDSII checksum is therefore used
when comparing layouts generated at different times.

## 11. Reproducibility Scope

The reference results establish repeatability across
two successful runs using the pinned environments.

Exact reproducibility on arbitrary tool versions,
operating systems and hardware configurations is
not assumed.

