// Optional compact distribution. First run python work/build.py.
// No dependencies outside Node.js. The normal build remains self-contained.
import { readFileSync, writeFileSync } from 'node:fs';
import { gunzipSync } from 'node:zlib';

// Store each of the five 32-bit lanes separately. A literal preserves all
// original bits, including signed zeros, normals, material IDs and colours.
// Distances below 128 are single symbols. For longer distances the symbol
// encodes the top bit, followed by the remaining bits of the distance.
function encodeMesh(bytes) {
  const start = 4 + new DataView(bytes.buffer, bytes.byteOffset).getUint32(0, true);
  const count = (bytes.length - start) / 20;
  if (!Number.isInteger(count) || count < 1) throw Error('Invalid vertex count');
  const words = new Uint32Array(bytes.slice(start).buffer);
  const packed = new Uint8Array(bytes.length * 2);
  packed.set(bytes.subarray(0, start));
  const trees = [];
  let pos = start, queue = 0, bits = 0;
  function write(value, n) {
    queue |= value << bits;
    bits += n;
    while (bits >= 8) {
      packed[pos++] = queue;
      queue >>>= 8;
      bits -= 8;
    }
  }
  for (let lane = 0; lane < 5; lane++) {
    const freq = new Uint32Array(160), distance = new Uint32Array(count);
    const seen = new Map();
    const symbol = d => d < 128 ? d : 121 + 31 - Math.clz32(d);
    for (let i = 0; i < count; i++) {
      const value = words[5*i + lane], last = seen.get(value);
      seen.set(value, i);
      distance[i] = last === undefined ? 0 : i - last;
      freq[symbol(distance[i])]++;
    }
    const pool = [], tree = [], code = [];
    for (let s = 0; s < freq.length; s++) {
      if (freq[s]) pool.push({ weight: freq[s], index: ~s });
    }
    if (pool.length === 1) pool.push({weight: 0, index: ~1});
    while (pool.length > 1) {
      pool.sort((a, b) => b.weight - a.weight || b.index - a.index);
      const a = pool.pop(), b = pool.pop();
      pool.push({weight: a.weight + b.weight, index: tree.length});
      tree.push(a.index, b.index);
    }
    function assign(index, path) {
      if (index < 0) code[~index] = path;
      else {
        assign(tree[index], path.concat(0));
        assign(tree[index + 1], path.concat(1));
      }
    }
    assign(tree.length - 2, []);
    trees.push(tree);
    for (let i = 0; i < count; i++) {
      const d = distance[i], s = symbol(d), path = code[s];
      for (let j = 0; j < path.length; j++) write(path[j], 1);
      if (s === 0) {
        const value = words[5*i + lane];
        write(value & 65535, 16);
        write(value >>> 16, 16);
      } else if (s >= 128) {
        const n = s - 121;
        write(d - (1 << n), n);
      }
    }
  }
  if (bits) packed[pos++] = queue;
  return { packed: packed.slice(0, pos), count, trees };
}

function decodeMesh(packed, count, trees) {
  const start = 4 + new DataView(packed.buffer, packed.byteOffset).getUint32(0, true);
  const words = new Uint32Array(count * 5);
  let pos = start, queue = 0, bits = 0;
  function read(n) {
    while (bits < n) {
      if (pos >= packed.length) throw Error('Missing vertex data');
      queue |= packed[pos++] << bits;
      bits += 8;
    }
    const result = queue & ((1 << n) - 1);
    bits -= n;
    queue >>>= n;
    return result;
  }
  for (let lane = 0; lane < 5; lane++) {
    const tree = trees[lane];
    for (let i = lane; i < words.length; i += 5) {
      let node = tree.length - 2;
      while (node >= 0) node = tree[node + read(1)];
      const s = ~node;
      if (s === 0) {
        words[i] = read(16) | (read(16) << 16);
      } else {
        const d = s < 128 ? s : (1 << (s - 121)) + read(s - 121);
        words[i] = words[i - 5*d];
      }
    }
  }
  const output = new Uint8Array(start + words.byteLength);
  output.set(packed.subarray(0, start));
  output.set(new Uint8Array(words.buffer), start);
  return output.buffer;
}

function compactPage(page, packedBase64, count, trees) {
  const source = "const raw=await assetBytes(DATA),out=await new Response(new Blob([raw]).stream().pipeThrough(new DecompressionStream('gzip'))).arrayBuffer();";
  if (!page.includes(source)) throw Error('Expected the standard build from work/build.py');
  const decoder = decodeMesh.toString().replace(/\r\n/g, '\n');
  const line = 'const raw = typeof Uint8Array.fromBase64 === "function" ? Uint8Array.fromBase64(DATA) : Uint8Array.from(atob(DATA), c => c.charCodeAt(0));\n' +
               ' const out = decodeMesh(raw, ' + count + ', ' + JSON.stringify(trees) + ');';
  return page.replace(/const DATA="[A-Za-z0-9+/=]+"/, () => 'const DATA="' + packedBase64 + '"')
             .replace(source, () => decoder + '\n ' + line);
}

const file = process.argv[2] || new URL('../outputs/烬月.html', import.meta.url);
const destination = process.argv[3] || file;
const page = readFileSync(file, 'utf8').replace(/\r\n?/g, '\n');
const match = page.match(/const DATA="([A-Za-z0-9+/=]+)"/);
if (!match || !page.includes("new DecompressionStream('gzip')")) {
  throw Error('Run python work/build.py before building the compact file.');
}
const input = gunzipSync(Buffer.from(match[1], 'base64'));
const { packed, count, trees } = encodeMesh(new Uint8Array(input));
if (!input.equals(Buffer.from(decodeMesh(packed, count, trees)))) {
  throw Error('Mesh failed the lossless round-trip check.');
}
const result = compactPage(page, Buffer.from(packed).toString('base64'), count, trees);
writeFileSync(destination, result, 'utf8');
console.log('Repacked', count, 'vertices into', Buffer.byteLength(result), 'bytes of HTML.');
