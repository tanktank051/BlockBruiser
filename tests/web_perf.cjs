// Start serve.cjs first. Requires Edge and playwright-core.
const {chromium} = require('playwright-core')
;(async()=>{
let browser=await chromium.launch({channel:'msedge',args:['--enable-unsafe-swiftshader','--disable-background-timer-throttling']})
let page=await browser.newPage({hasTouch:true,viewport:{width:1280,height:720}})
page.on('console',m=>console.log(m.type(),m.text().slice(0,200)))
page.on('pageerror',console.log)
let wait=ms=>page.waitForTimeout(ms)
await page.addInitScript(()=>{
let drawn=false
for(const name of ['drawArrays','drawElements','drawArraysInstanced','drawElementsInstanced']){
let proto=WebGL2RenderingContext.prototype,orig=proto[name]
proto[name]=function(...args){drawn=true;return orig.apply(this,args)}
}
window.framesLog=[]
function tick(t){if(drawn)framesLog.push(t);drawn=false;requestAnimationFrame(tick)}
requestAnimationFrame(tick)
})
await page.goto('http://127.0.0.1:8790/')
await wait(4000)
console.log(await page.evaluate(()=>{let gl=document.querySelector('canvas').getContext('webgl2');return gl.getParameter(gl.getExtension('WEBGL_debug_renderer_info').UNMASKED_RENDERER_WEBGL)}))
for (let [width,height] of [[1280,720],[390,844]]){
await page.setViewportSize({width,height});await wait(600)
let m=page.mouse
await m.move(...(width===1280?[813,388]:[78,631]));await m.down()
await page.evaluate(()=>framesLog.length=0)
let start=Date.now(),i=0
while(Date.now()-start<5500){
let t=(Date.now()-start)/1000
await m.move(width===1280?370+185*Math.sin(5*t):195+85*Math.sin(5*t),width===1280?360+210*Math.cos(4*t):465+125*Math.cos(4*t));i++}
let times=await page.evaluate(()=>framesLog)
let gaps=times.slice(1).map((t,j)=>t-times[j]).sort((a,b)=>a-b)
console.log({width,i,frames:times.length,fps:gaps.length*1000/(times.at(-1)-times[0]),p95:gaps[Math.floor(gaps.length*.95)]})
await page.keyboard.press('Escape');await m.up();await wait(300)}
await browser.close()
})().catch(e=>{console.error(e);process.exit(1)})
