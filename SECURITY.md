# Security and verification

## Boundaries

The composer handles no funds or assets. There is no owner, proxy, delegatecall, upgrade mechanism, privileged mint, transfer or external oracle. The only external contract call is STATICCALL for ERC-1271 signature validation. A malicious signer can reject or consume its caller's gas but cannot mutate state through that call. Caller and partner must be distinct and nonzero. Authorization is mutual: partner signs, intended acceptor submits. EIP-712 binds chain and verifying contract. Low-s and v checks constrain EOA signature malleability; pair existence prevents duplicate acceptance. No reliance on random seeds for financial fairness.

## Invariants tested

- Same unordered pair and section gives byte-identical output.
- Every score is 128 bytes; pitched notes stay in the designed register.
- A tie never follows a rest or begins a voice lane.
- Solo leaves the second melody lane silent; introduction reserves it.
- Duplicate, expired, wrong-recipient, wrong-chain and wrong-contract invitations fail.
- A contract wallet can consent via ERC-1271.
- Stored duet playback equals free preview.

Foundry: 12 tests, including 256 fuzz cases for each of two musical properties plus the cover renderer. Full local JSON-RPC invitation/acceptance additionally verifies the frontend ABI encoder against viem and checks transaction receipts. Test evidence is recorded separately from public network deployment evidence.

## Slither triage

Slither 0.11.6 analyzed the contract with 102 detectors. Eight findings reviewed:
- divide-before-multiply: intentional octave calculation, floor(degree/7)*12; changing order would make wrong notes.
- strict equality (two findings): finite category and bit-mask checks, not balances or adversarial equality assumptions.
- uninitialized local n: Solidity initializes this per-bar counter to zero; intentional.
- timestamp: invitation expiry, not randomness or financial pricing. Boundary is block.timestamp <= deadline.
- assembly: bounded 65-byte EOA signature decoding after length check.
- complexity: bounded score generation; four bars, two melody voices, eight ticks, no population-sized loop.
- low-level call: ERC-1271 STATICCALL; boolean, result length and magic value are checked.

No high-severity findings. Full reports and generated inheritance/function/authorization summaries are in evidence/. This review is not an independent audit.

## Remaining limits

A wallet address is not a person, and musical fingerprints can collide. There is no confidential onchain data. Transactions and logs are public; users must consent with this knowledge. A malicious RPC can lie or fail; users may verify source and read another provider. Browser audio rendering can vary across engines, despite deterministic scores. The player source can be preserved onchain, but network delivery and RPC availability remain operational dependencies.
