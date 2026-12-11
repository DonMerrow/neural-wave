# Reproducing Neural Wave v0.1.0

## Requirements

- Linux x86-64
- GNU assembler (as)
- GNU linker (ld)
- Bash and standard Linux utilities

No Python runtime, GPU or external machine learning
framework is required by the computational engines.

## Build the final architecture

Run from the repository root:

    mkdir -p build

    as --64 learning/037/spatial-dual.s \
        -o build/spatial-dual.o

    ld build/spatial-dual.o \
        -o build/spatial-dual

    as --64 learning/038/backward-dual.s \
        -o build/backward-dual.o

    ld build/backward-dual.o \
        -o build/backward-dual

    as --64 learning/040/update-dual.s \
        -o build/update-dual.o

    ld build/update-dual.o \
        -o build/update-dual

## Binary representation

All numerical records use little-endian IEEE 754
double-precision floating-point values.

Forward input:
- Two input amplitudes: 16 bytes
- 125 odd coefficients: 1,000 bytes
- 1,036 reciprocal connection coefficients: 8,288 bytes
- 125 even coefficients: 1,000 bytes
- Total: 10,304 bytes

Forward output:
- 32 temporal frames
- 125 spatial values per frame
- Total: 32,000 bytes

Backward input:
- Forward input: 10,304 bytes
- Forward history: 32,000 bytes
- Direct temporal adjoints: 32,000 bytes
- Total: 74,304 bytes

Backward output:
- 1,286 parameter gradients
- Total: 10,288 bytes

## Reproduce a preserved forward experiment

    ./build/spatial-dual \
        < learning/037/test-input.bin \
        > build/test-history.bin

    cmp build/test-history.bin \
        learning/037/test-history.bin

## Reproduce a preserved backward experiment

    ./build/backward-dual \
        < learning/038/test-backward-input.bin \
        > build/test-gradient.bin

    cmp build/test-gradient.bin \
        learning/038/test-gradient.bin

## Verify preserved research records

    for d in baseline/035 baseline/041 baseline/043; do
        (cd "$d" && sha256sum -c SHA256SUMS)
    done

## Experimental records

The baseline directories preserve model parameters,
predictions, numerical gradient comparisons and
evaluation results.

The learning directory preserves intermediate
architectural development.

This release is an experimental research snapshot.
The complete training workflow is not yet packaged
as a single automated reproduction command.
