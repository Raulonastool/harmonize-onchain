// SPDX-License-Identifier: MIT
pragma solidity 0.8.30;
import "../contracts/Harmonize.sol";
interface Vm { function addr(uint256) external returns(address); function sign(uint256,bytes32) external returns(uint8,bytes32,bytes32); function prank(address) external; function expectRevert(bytes4) external; function warp(uint256) external; function roll(uint256) external; function chainId(uint256) external; }
contract ContractSigner {
    bytes32 public expected;
    function set(bytes32 d) external { expected=d; }
    function isValidSignature(bytes32 d,bytes calldata) external view returns(bytes4) { return d==expected ? bytes4(0x1626ba7e) : bytes4(0xffffffff); }
}
contract HarmonizeTest {
    Vm constant vm = Vm(address(uint160(uint256(keccak256('hevm cheat code')))));
    Harmonize h; address a; address b;
    function setUp() public { h = new Harmonize(); a=vm.addr(11); b=vm.addr(22); vm.warp(100); vm.roll(10); }
    function signature(uint256 key,address inviter,address acceptor,uint64 deadline) internal returns(bytes memory) {
        (uint8 v,bytes32 r,bytes32 s)=vm.sign(key,h.invitationDigest(inviter,acceptor,deadline)); return abi.encodePacked(r,s,v);
    }
    function testMutualDuetAndReplay() public {
        bytes memory sig=signature(11,a,b,200); vm.prank(b); bytes32 id=h.harmonize(a,200,sig);
        (address first,uint64 formed,,address second)=h.duets(id);
        require(first== (a<b?a:b) && second==(a<b?b:a) && formed==10);
        require(keccak256(h.scoreSection(id,2))==keccak256(h.preview(a,b,2)));
        vm.expectRevert(Harmonize.AlreadyHarmonized.selector); vm.prank(b); h.harmonize(a,200,sig);
    }
    function testWrongAcceptorRejected() public {
        bytes memory sig=signature(11,a,b,200); vm.expectRevert(Harmonize.InvalidSignature.selector); vm.prank(address(99)); h.harmonize(a,200,sig);
    }
    function testExpiredRejected() public {
        bytes memory sig=signature(11,a,b,99); vm.expectRevert(Harmonize.Expired.selector); vm.prank(b); h.harmonize(a,99,sig);
    }
    function testCrossChainReplayRejected() public {
        bytes memory sig=signature(11,a,b,200); vm.chainId(999); vm.expectRevert(Harmonize.InvalidSignature.selector); vm.prank(b); h.harmonize(a,200,sig);
    }
    function testCrossContractReplayRejected() public {
        bytes memory sig=signature(11,a,b,200); Harmonize other=new Harmonize(); vm.expectRevert(Harmonize.InvalidSignature.selector); vm.prank(b); other.harmonize(a,200,sig);
    }
    function testContractWallet() public {
        ContractSigner signer=new ContractSigner(); signer.set(h.invitationDigest(address(signer),b,200)); vm.prank(b); h.harmonize(address(signer),200,hex"01");
    }
    function testInvalidSignatureAndPair() public {
        vm.expectRevert(Harmonize.InvalidSignature.selector); vm.prank(b); h.harmonize(a,200,hex"01");
        vm.expectRevert(Harmonize.InvalidPair.selector); h.preview(a,a,0);
        vm.expectRevert(Harmonize.InvalidSection.selector); h.preview(a,b,4);
    }
    function testFuzzScoreProperties(address x,address y,uint8 sec) public view {
        if (x==address(0)||y==address(0)||x==y) return; sec%=4;
        bytes memory s=h.preview(x,y,sec);
        require(s.length==128 && keccak256(s)==keccak256(h.preview(y,x,sec)));
        for(uint256 i; i<128; i++) {
            uint8 n=uint8(s[i]); require(n==0||n==255||(n>=36&&n<=95));
            if(n==255) require(i%32!=0 && uint8(s[i-1])!=0);
            if(sec==0&&i>=32&&i<64) require(n==0);
        }
        require(h.pairId(x,y)==h.pairId(y,x));
    }
    function testFuzzSolo(address x,uint8 sec) public view {
        if(x==address(0)) return; sec%=4; bytes memory s=h.preview(x,address(0),sec);
        for(uint256 i=32;i<64;i++) require(s[i]==0);
    }
    function testFuzzCover(address token,uint256 id,bytes32 field) public view { (string memory mime,bytes memory svg)=h.render(token,id,field); require(keccak256(bytes(mime))==keccak256("image/svg+xml") && svg.length>500); }
    function testGasPreview() public view { h.preview(a,b,2); }
    function testGasHarmonize() public { bytes memory sig=signature(11,a,b,200); vm.prank(b); h.harmonize(a,200,sig); }
}
