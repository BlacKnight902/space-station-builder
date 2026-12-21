# SCI-COM-001 — Communications Geometry, Link and Information-Delivery Model

**Status:** Specified · implementation not started · scientific validation open  
**Owner:** Environment for physical communications hardware/link; Civilization for information content, authority and knowledge; External Environment supplies remote nodes and ephemerides  
**Dependencies:** SCI-ORB-001, SCI-PWR-001, SCI-OBS-001, SCI-REL-001, HIC-001  
**Resolution:** endpoint/link and scheduled communication session.

## 1. Purpose

Represent whether two endpoints can communicate, with what directionality, availability, data rate, error/loss, latency, power and resource constraints. Physical connectivity is not instantaneous knowledge transfer. Communication delay and outage must affect command authority, information freshness and autonomous operations.

## 2. Evidence

- NASA SmallSat guidance identifies link budget as the first step and accounts for transmit power, antenna gains, range, noise, cable and atmospheric losses and link margin: https://www.nasa.gov/smallsat-institute/sst-soa/ground-data-systems-and-mission-operations/ (E2).
- NASA describes Near Space and Deep Space networks as distributed ground infrastructure supporting spacecraft communication and coverage: https://www.nasa.gov/directorates/space-operations/space-communications-and-navigation-scan-program/scan-outreach/fun-facts/ (E2).
- NASA deep-space communications material derives link data-rate constraints from transmitter/receiver characteristics, range and wavelength: https://ntrs.nasa.gov/api/citations/20000058135/downloads/20000058135.pdf (E2).
- NASA spacecraft telecommunications systems are selected for mission distance, frequency, data rate, power and mass: https://science.nasa.gov/learn/basics-of-space-flight/chapter11-2/ (E2).

## 3. State and units

Endpoint: position/time frame, antenna pattern/gain, pointing/attitude, frequency band, polarization, transmitter power W, receiver system temperature K, receiver sensitivity, coding/modulation, bandwidth Hz, supported protocols, duty cycle, power availability and equipment state.

Link: line-of-sight/occultation, range m, elevation/pointing angles, free-space path loss dB, atmospheric/obstruction losses where applicable, received carrier/noise, SNR or (E_b/N_0), link margin dB, achievable data rate bit/s, error probability/packet loss, contact window, latency s and queue backlog bits.

## 4. Model form

For a free-space link, use Friis transmission:
[
P_r=P_tG_tG_rleft(rac{lambda}{4pi R}ight)^2
]
where powers are consistent, gains are linear, (lambda) is wavelength (m) and (R) is range (m). Convert to decibels only with explicit reference units. Add cable, pointing, polarization, atmospheric, implementation and other losses as separate link-budget terms. Do not double-count losses.

Data rate is constrained by bandwidth, received SNR, modulation/coding and required error performance. Shannon capacity (C=Blog_2(1+mathrm{SNR})) is an upper bound for an idealized channel, not an achieved spacecraft rate. Actual throughput must use a supported coding/modulation profile and a validated margin/error model.

One-way propagation delay is (R/c); round-trip delay is at least (2R/c), plus processing, queueing and network delay. Geometry and occultation determine contact availability. A link that is geometrically visible may still fail due to pointing, power, interference, noise, congestion or equipment faults.

## 5. Inputs and outputs

Inputs: time-tagged endpoint ephemerides and frames; attitude/antenna orientation; station/ground network location; frequency, bandwidth, transmitter/receiver parameters; power allocation; equipment state; occultors; interference and atmospheric boundary; traffic queue and priority.

Outputs: contact windows; link margin; data rate; throughput; latency; outage and loss; energy consumption; backlog; and confidence/forecast uncertainty.

## 6. Information semantics and coupling

Commands and observations are messages with origin, destination, timestamp, sequence, authority, integrity, expiry, size and delivery status. Delivery is not execution. The receiver validates authority and command state through the shared command gateway. Expired or superseded messages are handled explicitly. Communication outages may require local autonomy but do not grant unbounded authority.

Power demand belongs to SCI-PWR-001; antenna pointing and orbital state to SCI-ORB-001/Environment; instrument data to SCI-OBS-001; hardware failure to SCI-REL-001; knowledge and institutional response to Civilization. External ground networks are explicit boundary actors, not assumed always available.

## 7. Uncertainty and omissions

Do not claim precise data rates without a complete link budget and hardware profile. Initial models may use calibrated link classes only if their valid geometry, distance, bandwidth and availability envelope is explicit. Full RF electromagnetic simulation, ionospheric/tropospheric propagation, detailed interference, coding theory and network routing can be omitted only where link availability, rate, latency and outage consequences are preserved.

## 8. Verification and validation

Verification: Friis analytical cases; dB/linear conversion; range and frequency scaling; propagation latency; occultation/contact windows; pointing and power failures; throughput cannot exceed configured channel capacity; queue conservation; packet loss/retry; message expiry/order; and no instantaneous transfer.

Validation: compare link-budget calculations against NASA/engineering examples and selected hardware profiles; validate contact geometry against independent ephemeris/occultation cases; compare achievable throughput and margin with link test data. Perform sensitivity and uncertainty analysis.

**Acceptance gate:** every link used by gameplay must derive availability, throughput and latency from explicit geometry/hardware/operations, or carry a clearly bounded validated abstraction.

## 9. Status

Specified at model-contract level. Communications geometry and data delivery are not yet implemented as an authoritative physical network.
