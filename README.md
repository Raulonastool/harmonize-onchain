# Harmonize

A melody in every wallet. A small Solidity composer makes two musical identities into a deterministic 16-bar, four-voice piece. All pitches, rests, ties and percussion triggers come from the contract. The dependency-free browser synthesizes the returned score with Web Audio.

## Live deployment

[Play Harmonize on Base](https://t-k5bpagtxbpoz4wk4xnsdetwiybd4acela7wliayvonbglat4ri4q.abxcontent.app/). No wallet connection is needed to listen.

Composer: `0xE473bfF4e131ad3F403b77b2D824Ca7669FBB80E`. ABX SeriesCode: `0x78b35e1b689505a95404aE7D987DD165c9fC810B`, token 0. Both are deployed on Base (8453) and rehearsed on Base Sepolia (84532). All six deployment transactions were sponsored by ABX. Mainnet transaction hashes are in `evidence/mainnet-deployment.json`; rehearsal hashes are in `evidence/testnet-deployment.json`. Composer source is Sourcify exact-match verified on both networks.

[Public testnet rehearsal](https://t-ez24u462k32qzjrexjtxrewoldkkrl4ivxscgvjvysrcjcibgozq.abxcontent.app/).

## Run locally

Requires Node 22.13+, npm, and Foundry. Install dependencies with `npm ci`. Run `forge test`, then start `anvil --host 127.0.0.1 --port 8545` in another terminal. Run `node scripts/local-deploy.mjs`, `npm run build`, and `npm run dev`. Open http://127.0.0.1:4173. The local deployment uses Anvil's disposable unlocked accounts, never a real key.

`node scripts/check-local.mjs` exercises a signed EIP-712 invitation, acceptance, receipt, score replay, symmetry and duplicate rejection on that local chain. Run it against a fresh local deployment.

## Musical system

16 bars at 108 BPM, in four sections: introduction, answer, together, home. Two pulse voices, triangle bass and noise percussion. Eight contour choices, four onset patterns, two articulation modes and four pulse-width choices derive from a wallet fingerprint. Chord movement and bounded transformations give the voices common grammar. Identity is deterministic, not a guarantee of unique musical output or a proof of personhood.

`preview(address,address,uint8)` returns one four-bar section. Use zero as the second address for solo playback. Duets canonically sort their addresses. Each section is 128 bytes: four 32-byte voice lanes, one byte per eighth-note tick. 0 means silence, 255 extends the previous note, and other values are MIDI notes (noise lane: 36 kick, 38 snare, 42 hi-hat). No browser-side pitch generation or cloud music service.

`identity(address)` returns the fingerprint used for timbre/articulation. `harmonize(partner,deadline,signature)` accepts the partner's EIP-712 invitation. Invitations bind inviter, acceptor, expiry, chain ID and contract. EOA and ERC-1271 contract signatures are supported. One persistent duet per unordered pair per deployed contract. `scoreSection(id,section)` reproduces the stored duet. Records occupy two storage slots (64 bytes); this excludes events, transaction data and shared deployment costs.

The composer is non-upgradeable, has no owner, accepts no ETH, handles no tokens and cannot change previously recorded duets. Musical state depends on the pair, not volatile block randomness; the formation block records the encounter without changing its melody. The ABX player collection has separate creator controls, which must not be confused with composer immutability.

## Player

Paste two addresses; listen solo or together without connecting a wallet. Connect an injected browser wallet to create an invitation. Share its fragment URL yourself. The intended recipient accepts through their wallet. Listening and signing invitations incur no transaction fee. Acceptance has a network fee; deployment sponsorship does not imply sponsored end-user transactions.

The app makes RPC requests only when needed for listening or transactions. It has no analytics, cookies, persistent browser storage, backend accounts, payments or database. Hosting and RPC infrastructure still receive network metadata. Public wallet interactions are public and cannot be deleted.

## Build and preservation

`deployment.json` selects the network, composer, public RPC and public invitation origin. `npm run build` produces a self-contained `dist/index.html` and `dist/instrument.js` suitable for ABX onchain script storage. The latter embeds the complete HTML player, no CDN libraries or remote fonts. Source remains in `contracts/`, `src/`, and `scripts/`. ABX CLI deployment follows a reviewed dry-run and sponsored testnet rehearsal before mainnet.

## Verification

See `evidence/` and `SECURITY.md` for measured checks. Local tests are not public-testnet proof. A deployment is not declared complete until its transaction and public player are verified.

## Attribution

Original composition rules, sound synthesis, interface and Solidity created for the Taskmarket ABX bounty. Inspired by the constraints of early console music; no Zelda or Pokemon melodies, samples, logos or assets are used. MIT-licensed project code. Development dependencies: viem (MIT), esbuild (MIT). Solidity compiler GPL-3.0; Foundry MIT/Apache-2.0. ABX tooling is maintained by Art Blocks; see its distributed license and source. No third-party runtime JavaScript is shipped in the player.

## Scrolling repair status

The ABX canvas wrapper originally inherited `overflow:hidden` into the page. CSS now restores document scrolling, wraps narrow controls, and constrains grid widths. Verified in the wrapper at desktop and 390px mobile widths, including reaching the footer and opening disclosures. The public Base Sepolia repair is confirmed; Base publication is pending sponsorship budget renewal. See `evidence/scroll-fix-status.json`. The build preserves the original large script chunk and appends the CSS patch to reduce the pending Base update to one changed chunk.
