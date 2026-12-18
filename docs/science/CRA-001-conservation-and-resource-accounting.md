# CRA-001: Conservation and Resource Accounting Specification

**Version:** 0.1.0 · **Status:** Draft baseline; direct-solar power accounting specified, station-wide ledgers remain open.  
**Authority:** Owner-accepted SSB scientific realism standard, 18 December 2026.

## Purpose

Make every physical resource and energy transformation auditable. A resource cannot appear, disappear, change quality or become available without an explicit process, transfer, conversion, storage or loss.

## Governing distinctions

- Power is a rate of energy transfer, measured in watts (J/s).
- Energy is an amount, measured in joules or a declared derived unit such as Wh.
- Irradiance is power per area, W/m².
- Inventory is not the same as availability at a consumer.
- Quantity is not the same as quality or grade.
- Recovered material/water is not virgin input.
- Installed capacity is not delivered output.
- Losses require a physical cause and accounting boundary.

## Accounting boundaries

Every model must identify:
- Initial state and boundary.
- Inputs/outputs and transfers.
- Conversion efficiency and residuals.
- Stored quantities and state of charge/quality.
- Leakage, venting, heat rejection, degradation or other losses.
- Time interval and numerical rounding.
- Conservation residual and acceptable error.

## ORB-ILL-001 energy contract

For the direct-solar model:
- Irradiance (F) is in W/m².
- Active array area (A) is in m².
- Efficiency (eta), incidence (mu), and visible fraction (V) are dimensionless.
- Direct array output (P=F A eta mu V) is in W.
- The current code floors fixed-point stages to integer W and records the method.
- This is generation power, not energy delivered to a bus or stored in a battery.

A downstream Environment energy ledger must integrate power over elapsed simulation time, account for conversion/distribution losses, charge/discharge efficiency, storage limits, curtailment and heat. A 1-minute game tick is not permission to treat watts as watt-hours.

## Required conservation checks

- Energy input from generation and storage must equal delivered loads + stored-energy change + accounted losses, within declared numerical tolerance.
- Battery state of charge must remain within capacity.
- Conversion losses must be non-negative and accounted as heat or another specified sink.
- No system may use more energy than was generated, drawn from storage or explicitly imported.
- Resource transfers conserve total quantity unless a conversion/loss is recorded.
- Rounding residuals must be bounded and not accumulate invisibly.

## Scope still open

This v0.1 baseline does not yet specify complete station power buses, storage chemistry/ageing, thermal coupling, electrical fault protection, water/atmosphere/waste mass balances or resource-quality ledgers. The current ORB-ILL-001 output is not integrated into the station power model.
