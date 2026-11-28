import fs from 'node:fs/promises';
import { transform } from 'esbuild';
import { toFunctionSelector } from 'viem';
const artifact=JSON.parse(await fs.readFile('out/Harmonize.sol/Harmonize.json','utf8'));
const config=JSON.parse(await fs.readFile('deployment.json','utf8'));
config.runtimeBytes=(artifact.deployedBytecode.object.length-2)/2;
config.selectors={identity:toFunctionSelector('identity(address)'),preview:toFunctionSelector('preview(address,address,uint8)'),harmonize:toFunctionSelector('harmonize(address,uint64,bytes)')};
let html=await fs.readFile('src/index.html','utf8');
const styleSource=await fs.readFile('src/style.css','utf8');
const css=(await transform(styleSource,{loader:'css',minify:true})).code;
const js=(await transform(await fs.readFile('src/app.js','utf8'),{loader:'js',minify:true,target:'es2020'})).code;
html=html.replace('/*STYLE*/',css).replace('/*CONFIG*/','window.HARMONIZE_CONFIG='+JSON.stringify(config)+';').replace('/*APP*/',js);
await fs.mkdir('dist/source',{recursive:true});await fs.writeFile('dist/index.html',html);
await fs.copyFile('contracts/Harmonize.sol','dist/source/Harmonize.sol');
for(const f of ['README.md','LICENSE']){try{await fs.copyFile(f,'dist/source/'+f)}catch{}}
// ABX script is self-contained. It changes no musical decisions; all notes are read from the contract.
// Keep the original large chunk byte-identical; append the small wrapper fix.
const marker='/* ABX\'s canvas-first wrapper disables document scrolling. Restore page flow. */';
const [baseStyle,patchStyle]=styleSource.split(marker);
const baseCss=(await transform(baseStyle,{loader:'css',minify:true})).code;
const patchCss=(await transform(patchStyle||'',{loader:'css',minify:true})).code;
const scriptHtml=html.replace(css,baseCss);
const patch=patchCss?'\n(()=>{const style=document.createElement("style");style.textContent='+JSON.stringify(patchCss)+';document.head.appendChild(style)})();':'';
await fs.writeFile('dist/instrument.js','document.open();document.write([\n'+scriptHtml.match(/[\s\S]{1,4000}/g).map(x=>JSON.stringify(x)).join(',\n')+'\n].join(""));document.close();'+patch);
console.log(JSON.stringify({htmlBytes:Buffer.byteLength(html),scriptBytes:(await fs.stat('dist/instrument.js')).size,composerBytes:config.runtimeBytes}));
