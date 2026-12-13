# Neural Wave

## A Trainable Spatiotemporal Neural Field in Native Assembly

**Author:** Don Merrow, Developer
**Research assistance:** Alice 1.0 (ChatGPT)
**Version:** 0.1.0
**Date:** December 11, 2026
**Origin:** Canada

## Abstract

Neural Wave explores an alternative neural computational
architecture based on distributed interactions across three
spatial dimensions and one temporal dimension.

Rather than requiring every computational path to converge
on a single central point, the architecture allows intermediate
computational states to emerge throughout a spatial field
and participate in subsequent temporal interactions.

The experimental implementation uses native x86-64 assembly
and double-precision floating-point arithmetic.

## Architecture

- Three spatial dimensions and one temporal dimension.
- 5 x 5 x 5 spatial lattice.
- 125 spatial nodes.
- 1,036 reciprocal connections.
- 32 temporal iterations.
- 125 trainable odd nonlinear coefficients.
- 125 trainable even nonlinear coefficients.
- 1,286 total trainable parameters.
- 10,288 bytes of parameter storage.
- FP64 numerical precision.

The computational field evolves through local interactions,
reciprocal connections and nonlinear responses.

Learning modifies the internal dynamics of the field rather
than relying exclusively on an external prediction layer.

## Mathematical Model

For each spatial node i:

    u_i(t+1) =
        2*u_i(t) - u_i(t-1)
        + sum_j c_ij * (u_j(t) - u_i(t))
        - beta_i * u_i(t)^3 / (2 + u_i(t)^2)
        - gamma_i * u_i(t)^2 / (2 + u_i(t)^2)

The odd and even nonlinear responses provide different
symmetry properties within the computational field.

Reciprocal connections are represented by shared coefficients.

Analytical differentiation propagates learning signals
backward through the spatial and temporal dynamics.

## Numerical Verification

All 1,286 analytical parameter gradients were independently
compared against central finite-difference approximations.

- Forward simulations: 2,572
- Gradients verified: 1,286 / 1,286
- Failed gradients: 0
- Invalid gradients: 0
- Maximum absolute error: 6.370206584449534e-10
- Numerical acceptance threshold: 1e-7

Verification was performed at a selected nonzero-gamma
configuration.

## Experimental Learning

The initial physics benchmark investigates learning the
relationship F = m * a using distributed internal objectives.

- Training examples: 100
- Validation examples: 36
- Independent test examples: 400
- Training epochs: 20
- Parameter updates: 2,000

## Independent Generalization Results

The independent test dataset contains no overlapping input
pairs with the training or validation datasets.

Neither model was retrained on these examples.

| Metric | Odd field | Dual nonlinear field |
|---|---:|---:|
| Force t20 RMSE | 0.172198348 | 0.161237435 |
| Force t32 RMSE | 0.201015749 | 0.154766838 |
| Force t20 MAE | 0.127005487 | 0.118825049 |
| Force t32 MAE | 0.144429857 | 0.110501976 |
| Maximum t20 error | 0.539047560 | 0.522807351 |
| Maximum t32 error | 0.654028275 | 0.531333694 |

The dual nonlinear architecture reduced independent
t32 force RMSE by approximately 23.01 percent relative
to the original odd nonlinear architecture.

## Research Environment

- Linux x86-64
- AMD Ryzen 9 5900X
- GNU assembler
- GNU linker
- Native assembly computational engines
- Bash and standard Linux utilities for experimentation

No Python runtime, GPU computation or external machine
learning framework is required by the experimental engines.

## Research Organization

- baseline/: preserved experimental checkpoints and results
- learning/: architectural development and learning experiments
- datasets/: original physics datasets
- gradients/: analytical and numerical differentiation
- features/: early external readout experiments
- models/: early trained readout parameters
- results/: wave propagation experiments

Important preserved baselines:

- baseline/032: adaptive reciprocal connections
- baseline/035: multi-example odd nonlinear learning
- baseline/041: dual nonlinear learning
- baseline/043: independent generalization benchmark

## Production Use

Alice 3.0 uses Neural Wave in its production training workflow on Mother.

## Limitations

The results demonstrate differentiable distributed wave
dynamics and measurable internal parameter learning.

The architecture has not demonstrated superiority over
conventional neural networks or general-purpose reasoning.

An earlier conventional affine baseline achieved lower
validation force prediction error. That baseline was not
evaluated on the final independent 400-example dataset.

The exact multiplication equation remains the ground truth.

The current experiments use manually selected spatial and
temporal objectives, a small lattice, positive input pairs
and a limited number of training runs.

The four-dimensional description refers to computational
space and discrete time, not physical spacetime simulation.

## Research Philosophy

Explore.
Measure.
Verify.
Preserve.
Publish.

Successful and unsuccessful experiments are both valuable
parts of the research record.

## Acknowledgments

See ACKNOWLEDGMENTS.md.

## License

Released under the [MIT License](LICENSE).
