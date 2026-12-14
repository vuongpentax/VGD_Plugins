// Dựng runtime/vgd_render/vendor/three.bundle.js. Đích chrome88 = trình duyệt của SketchUp 2022/2023 (CEF 88).
import { build } from 'esbuild';
import { readFileSync, copyFileSync } from 'node:fs';

const out = new URL('../../runtime/vgd_render/vendor/', import.meta.url);
const version = JSON.parse(readFileSync(new URL('node_modules/three/package.json', import.meta.url))).version;
await build({
  entryPoints: [new URL('entry.js', import.meta.url).pathname],
  bundle: true,
  minify: true,
  format: 'iife',
  target: 'chrome88',
  legalComments: 'none',
  banner: { js: `/* three.js ${version} (MIT, xem THREE_LICENSE.txt) + GLTFLoader, OrbitControls, RoomEnvironment, Sky, HDRLoader, RectAreaLightUniformsLib, EffectComposer, RenderPass, GTAOPass, UnrealBloomPass, OutputPass, SSRPass, SMAAPass, BokehPass, ShaderPass, VignetteShader. Dựng bằng dev/three_bundle/build.mjs, không sửa tay. */` },
  outfile: new URL('three.bundle.js', out).pathname
});
copyFileSync(new URL('node_modules/three/LICENSE', import.meta.url), new URL('THREE_LICENSE.txt', out));
console.log('three', version, '->', new URL('three.bundle.js', out).pathname);
