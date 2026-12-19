import { readFileSync, readdirSync } from 'node:fs';
const files = ['src/styles/global.css', ...readdirSync('src/components').map(f => `src/components/${f}`)];
const css = files.map(f => readFileSync(f, 'utf8')).join('\n');
const fail = [];
if (!css.includes('text-size-adjust: 100%')) fail.push('sem text-size-adjust: 100%');
for (const m of css.matchAll(/font-size:\s*clamp\(([\d.]+)rem,\s*([\d.]+)vw/g)) {
  const [min, vw] = [parseFloat(m[1]), parseFloat(m[2])];
  if (min > 1.75 && min * 16 > 320 * vw / 100 + 8) fail.push(`clamp com piso alto demais: ${m[0]}`);
}
if (fail.length) { console.error(fail.join('\n')); process.exit(1); }
console.log('responsive ok: text-size-adjust e pisos de clamp fluidos em 320px');
