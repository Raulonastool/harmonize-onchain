// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;

/// @notice A deterministic four-voice instrument and consensual duet registry.
/// @dev No owner, upgrade path, payable methods, token transfers or external data feeds.
contract Harmonize {
    struct Duet { address first; uint64 formedAt; uint16 arrangement; address second; }
    mapping(bytes32 => Duet) public duets;
    event Harmonized(bytes32 indexed id, address indexed first, address indexed second, uint64 formedAt);
    error InvalidPair(); error Expired(); error InvalidSignature(); error AlreadyHarmonized(); error InvalidSection();
    bytes32 private constant INVITATION_TYPEHASH = keccak256("Invitation(address inviter,address acceptor,uint64 deadline)");
    uint256 private constant HALF_ORDER = 0x7fffffffffffffffffffffffffffffff5d576e7357a4501ddfe92f46681b20a0;
    bytes8 private constant SCALE = hex"0002040507090b0c";
    bytes16 private constant ROOTS = hex"00000504000301040503000403040000";
    // Eight composed contours, eight chord-position choices each (root/third/fifth/octave).
    bytes8 private constant MOTIFS = hex"1241021032140213";

    function identity(address wallet) public pure returns (uint32) {
        if (wallet == address(0)) revert InvalidPair();
        return uint32(uint256(keccak256(abi.encodePacked("HARMONIZE_IDENTITY_V1", wallet))));
    }
    function pairId(address a, address b) public pure returns (bytes32) {
        (a,b) = _sort(a,b);
        return keccak256(abi.encodePacked("HARMONIZE_DUET_V1",a,b));
    }
    function _sort(address a, address b) private pure returns (address,address) {
        if (a == address(0) || b == address(0) || a == b) revert InvalidPair();
        return a < b ? (a,b) : (b,a);
    }
    function domainSeparator() public view returns (bytes32) {
        return keccak256(abi.encode(
            keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)"),
            keccak256("Harmonize"), keccak256("1"), block.chainid, address(this)));
    }
    /// @notice ABX field-renderer interface: a self-contained cover, including for unminted ids.
    function render(address, uint256, bytes32) external pure returns (string memory, bytes memory) {
        return ("image/svg+xml", bytes('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 800 800"><rect width="800" height="800" fill="#141714"/><g font-family="monospace" fill="#a2ab9a"><text x="64" y="88" font-size="16">AN ONCHAIN INSTRUMENT / VOL. 01</text><text x="64" y="725" font-size="16">TWO IDENTITIES. FOUR VOICES.</text></g><text x="60" y="220" font-family="sans-serif" font-size="90" letter-spacing="-5" fill="#f1f3e9">harmonize</text><g stroke="#343a31"><path d="M64 340H736M64 420H736M64 500H736M64 580H736"/></g><g fill="#d1f58d"><path d="M64 318h24v10H64zM112 298h24v10h-24zM160 278h72v10h-72zM256 308h48v10h-48zM448 318h24v10h-24zM496 298h24v10h-24zM544 278h72v10h-72zM640 308h96v10h-96z"/></g><g fill="#b9b5f6"><path d="M256 378h72v10h-72zM352 398h24v10h-24zM400 408h48v10h-48zM496 378h72v10h-72zM592 398h24v10h-24zM640 408h96v10h-96z"/></g><path d="M64 478h96v8H64zM256 488h96v8h-96zM448 478h96v8h-96zM640 488h96v8h-96z" fill="#849e9a"/><path d="M256 564h8v6h-8zM352 564h8v6h-8zM448 564h8v6h-8zM544 564h8v6h-8zM640 564h8v6h-8z" fill="#7b8971"/></svg>'));
    }
    function invitationDigest(address inviter, address acceptor, uint64 deadline) public view returns (bytes32) {
        return keccak256(abi.encodePacked(hex"1901",domainSeparator(),
            keccak256(abi.encode(INVITATION_TYPEHASH,inviter,acceptor,deadline))));
    }
    /// @notice The caller accepts an invitation signed by their partner. No payment is accepted.
    function harmonize(address partner, uint64 deadline, bytes calldata signature) external returns (bytes32 id) {
        (address a,address b) = _sort(msg.sender,partner);
        if (block.timestamp > deadline) revert Expired();
        id = pairId(a,b);
        if (duets[id].first != address(0)) revert AlreadyHarmonized();
        bytes32 digest = invitationDigest(partner,msg.sender,deadline);
        if (partner.code.length != 0) {
            (bool ok,bytes memory result) = partner.staticcall(abi.encodeWithSelector(bytes4(0x1626ba7e),digest,signature));
            if (!ok || result.length < 32 || abi.decode(result,(bytes4)) != 0x1626ba7e) revert InvalidSignature();
        } else {
            if (signature.length != 65) revert InvalidSignature();
            bytes32 r; bytes32 s; uint8 v;
            assembly { r := calldataload(signature.offset) s := calldataload(add(signature.offset,32)) v := byte(0,calldataload(add(signature.offset,64))) }
            if (uint256(s) > HALF_ORDER || (v != 27 && v != 28) || ecrecover(digest,v,r,s) != partner) revert InvalidSignature();
        }
        duets[id] = Duet(a,uint64(block.number),uint16(uint256(id)),b);
        emit Harmonized(id,a,b,uint64(block.number));
    }
    function scoreSection(bytes32 id,uint8 section) external view returns (bytes memory) {
        Duet memory d = duets[id];
        if (d.first == address(0)) revert InvalidPair();
        return preview(d.first,d.second,section);
    }
    /// @notice 128 bytes: four voices x 32 eighth-note ticks. 0=rest, 255=tie, otherwise MIDI note.
    /// @dev b=0 makes a solo. Duets are symmetric. No browser-side note selection is needed.
    function preview(address a,address b,uint8 section) public pure returns (bytes memory score) {
        if (section > 3) revert InvalidSection();
        if (b != address(0)) (a,b) = _sort(a,b);
        uint32 ia = identity(a);
        uint32 ib = b == address(0) ? 0 : identity(b);
        uint256 pair = b == address(0) ? uint256(ia) : uint256(pairId(a,b));
        uint8 key = uint8((pair >> 16) % 5); // C through E: bounded register, shared tonic.
        score = new bytes(128);
        for (uint8 bar; bar < 4; ++bar) {
            uint8 globalBar = section * 4 + bar;
            uint8 root = uint8(ROOTS[globalBar]);
            for (uint8 voice; voice < 2; ++voice) {
                if (voice == 1 && b == address(0)) continue;
                if (section == 0 && voice == 1) continue;
                if (section == 1 && voice == 0 && bar < 3 && b != address(0)) continue;
                uint32 ident = voice == 0 ? ia : ib;
                uint8 mask = _rhythm(uint8((ident >> 3) & 3));
                // During the meeting, the answering voice uses gaps left by the lead.
                if (voice == 1 && section >= 2) mask = uint8(~_rhythm(uint8((ia >> 3) & 3))) & 0x55;
                if (mask == 0) mask = 0x40;
                uint8 n;
                for (uint8 tick; tick < 8; ++tick) {
                    uint256 pos = uint256(voice)*32 + uint256(bar)*8 + tick;
                    if ((mask & (uint8(1) << tick)) != 0) {
                        uint8 degree = _degree(uint8(ident & 7),uint8((bar%2)*4+n));
                        // Strong beats are chord tones; the contour is retained within each chord.
                        uint8 note = _pitch(root + degree, key, voice == 0 ? 60 : 48);
                        if (section == 3 && bar == 3) note = (voice == 0 ? 72 : 64) + key;
                        score[pos] = bytes1(note);
                        ++n;
                    } else if (tick > 0 && score[pos-1] != 0 && ((ident >> 5) & 1) == 0) {
                        score[pos] = bytes1(uint8(255));
                    }
                }
            }
            // A slow root/fifth bass supports the harmonic path.
            uint256 bass = 64 + uint256(bar)*8;
            score[bass] = bytes1(_pitch(root,key,36));
            score[bass+1] = 0xff; score[bass+2] = 0xff;
            score[bass+4] = bytes1(_pitch(globalBar == 15 ? 0 : root+4,key,36));
            score[bass+5] = 0xff; score[bass+6] = 0xff;
            // Percussion enters after the introduction and withdraws at the cadence.
            if (section > 0 && globalBar < 15) {
                uint256 drums = 96 + uint256(bar)*8;
                score[drums] = 0x24; score[drums+2] = 0x2a;
                score[drums+4] = 0x26; score[drums+6] = 0x2a;
            }
        }
    }
    function _rhythm(uint8 r) private pure returns (uint8) {
        return uint8(bytes4(hex"45519549")[r]);
    }
    function _degree(uint8 motif,uint8 n) private pure returns (uint8) {
        // Each contour is a rotation/reflection of a small composed vocabulary.
        uint8 choice = uint8(MOTIFS[(n + motif) & 7]);
        uint8 step = (choice >> ((motif & 1)*4)) & 3;
        if ((motif & 4) != 0) step = 3-step;
        return step == 3 ? 7 : step*2;
    }
    function _pitch(uint8 degree,uint8 key,uint8 base) private pure returns (uint8) {
        return base + key + uint8(SCALE[degree%7]) + 12*(degree/7);
    }
}
