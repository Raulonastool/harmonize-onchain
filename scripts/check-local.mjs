import fs from 'node:fs/promises';import assert from 'node:assert/strict';import {createPublicClient,createWalletClient,http,encodeFunctionData,keccak256} from 'viem';import {foundry} from 'viem/chains';
const p=createPublicClient({chain:foundry,transport:http('http://127.0.0.1:8545')}),w=createWalletClient({chain:foundry,transport:http('http://127.0.0.1:8545')});
const d=JSON.parse(await fs.readFile('deployment.json')),artifact=JSON.parse(await fs.readFile('out/Harmonize.sol/Harmonize.json'));const [a,b,c]=await w.getAddresses(),read=(functionName,args)=>p.readContract({address:d.address,abi:artifact.abi,functionName,args});
const block=await p.getBlock(),deadline=block.timestamp+86400n;
const typed={domain:{name:'Harmonize',version:'1',chainId:31337,verifyingContract:d.address},primaryType:'Invitation',types:{Invitation:[{name:'inviter',type:'address'},{name:'acceptor',type:'address'},{name:'deadline',type:'uint64'}]},message:{inviter:a,acceptor:b,deadline}};
const signature=await w.signTypedData({account:a,...typed});
const gas=await p.estimateContractGas({address:d.address,abi:artifact.abi,functionName:'harmonize',args:[a,deadline,signature],account:b});
const hash=await w.writeContract({address:d.address,abi:artifact.abi,functionName:'harmonize',args:[a,deadline,signature],account:b});const receipt=await p.waitForTransactionReceipt({hash});assert.equal(receipt.status,'success');
const id=await read('pairId',[a,b]);const scoreHashes=[];for(let s=0;s<4;s++){const live=await read('scoreSection',[id,s]),preview=await read('preview',[a,b,s]);assert.equal(live,preview);assert.equal(live,await read('preview',[b,a,s]));scoreHashes.push(keccak256(live))}
let replayRejected=false;try{await p.simulateContract({address:d.address,abi:artifact.abi,functionName:'harmonize',args:[a,deadline,signature],account:b})}catch{replayRejected=true}assert(replayRejected);
// Verify the dependency-free browser's ABI encoder against viem.
const uint=x=>BigInt(x).toString(16).padStart(64,'0'),word=x=>x.slice(2).padStart(64,'0'),sig=signature.slice(2);
const actual=encodeFunctionData({abi:artifact.abi,functionName:'harmonize',args:[a,deadline,signature]});const manual=actual.slice(0,10)+word(a)+uint(deadline)+uint(96)+uint(sig.length/2)+sig.padEnd(Math.ceil(sig.length/64)*64,'0');assert.equal(actual.toLowerCase(),manual.toLowerCase());
const metrics={network:'anvil local only',contract:d.address,transaction:hash,duetId:id,estimatedTransactionGas:gas.toString(),actualTransactionGas:receipt.gasUsed.toString(),scoreSectionHashes:scoreHashes,replayRejected,abiEncodingMatches:true};await fs.writeFile('evidence/local-e2e.json',JSON.stringify(metrics,null,2));console.log(metrics);
