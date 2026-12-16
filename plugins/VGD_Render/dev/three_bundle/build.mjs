// Dựng runtime/vgd_render/vendor/three.bundle.js. Đích chrome88 = trình duyệt của SketchUp 2022/2023 (CEF 88).
import { build } from 'esbuild';
import { readFileSync, copyFileSync, writeFileSync } from 'node:fs';

const out = new URL('../../runtime/vgd_render/vendor/', import.meta.url);
const pkg = (name) => JSON.parse(readFileSync(new URL(`node_modules/${name}/package.json`, import.meta.url))).version;
const version = pkg('three');
await build({
  entryPoints: [new URL('entry.js', import.meta.url).pathname],
  bundle: true,
  minify: true,
  format: 'iife',
  target: 'chrome88',
  legalComments: 'none',
  banner: { js: `/* three.js ${version} (MIT, xem THREE_LICENSE.txt) + GLTFLoader, OrbitControls, RoomEnvironment, Sky, HDRLoader, RectAreaLightUniformsLib, EffectComposer, RenderPass, GTAOPass, UnrealBloomPass, OutputPass, SSRPass, SMAAPass, BokehPass, ShaderPass, VignetteShader; three-gpu-pathtracer ${pkg('three-gpu-pathtracer')} và three-mesh-bvh ${pkg('three-mesh-bvh')} (MIT, xem PATHTRACER_LICENSE.txt). Dựng bằng dev/three_bundle/build.mjs, không sửa tay. */` },
  outfile: new URL('three.bundle.js', out).pathname
});
copyFileSync(new URL('node_modules/three/LICENSE', import.meta.url), new URL('THREE_LICENSE.txt', out));
const lic = (name) => `${name} ${pkg(name)}\n\n` + readFileSync(new URL(`node_modules/${name}/LICENSE`, import.meta.url), 'utf8');
writeFileSync(new URL('PATHTRACER_LICENSE.txt', out), lic('three-gpu-pathtracer') + '\n\n' + lic('three-mesh-bvh'));
console.log('three', version, '->', new URL('three.bundle.js', out).pathname);
