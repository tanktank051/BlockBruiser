// Run with Node.js. Only serve files produced by the Web export.
const http = require('node:http')
const fs = require('node:fs')
const path = require('node:path')
const zlib = require('node:zlib')
const types = {html:'text/html', js:'application/javascript', wasm:'application/wasm', png:'image/png', pck:'application/octet-stream'}
const root = path.join(__dirname, 'build', 'web')
const files = new Map()
for (const name of fs.readdirSync(root)) {
  const type = types[name.split('.').pop()]
  if (!type || !name.startsWith('index.')) continue
  const raw = fs.readFileSync(path.join(root, name))
  files.set('/'+name, {type, raw, gzip:zlib.gzipSync(raw,{level:3})})
}
http.createServer((req,res)=>{
  const file = files.get(req.url === '/' ? '/index.html' : req.url)
  if (!file) return res.writeHead(404).end()
  const gzip = /\bgzip\b/.test(req.headers['accept-encoding'] || '')
  const body = gzip ? file.gzip : file.raw
  res.writeHead(200, {'Content-Type':file.type,'Content-Length':body.length,'Content-Encoding':gzip?'gzip':'identity','Vary':'Accept-Encoding'})
  res.end(body)
}).listen(8790,'127.0.0.1',()=>console.log('http://127.0.0.1:8790/'))
