// Gom three.js và các phần mở rộng VGD Render cần thành MỘT file chạy được bằng <script> (biến toàn cục THREE).
// HtmlDialog mở trang bằng file://, Chromium chặn nạp ES module từ file:// nên không dùng import trực tiếp được.
import * as core from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';
import { RoomEnvironment } from 'three/addons/environments/RoomEnvironment.js';
import { Sky } from 'three/addons/objects/Sky.js';
import { HDRLoader } from 'three/addons/loaders/HDRLoader.js';
import { RectAreaLightUniformsLib } from 'three/addons/lights/RectAreaLightUniformsLib.js';
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/addons/postprocessing/RenderPass.js';
import { GTAOPass } from 'three/addons/postprocessing/GTAOPass.js';
import { UnrealBloomPass } from 'three/addons/postprocessing/UnrealBloomPass.js';
import { OutputPass } from 'three/addons/postprocessing/OutputPass.js';
import { SSRPass } from 'three/addons/postprocessing/SSRPass.js';
import { SMAAPass } from 'three/addons/postprocessing/SMAAPass.js';
import { BokehPass } from 'three/addons/postprocessing/BokehPass.js';
import { ShaderPass } from 'three/addons/postprocessing/ShaderPass.js';
import { VignetteShader } from 'three/addons/shaders/VignetteShader.js';
// Path tracing khi xuất ảnh (bản WebGL cuối cùng; từ 0.0.29 thư viện chỉ còn WebGPU, SketchUp không có).
import { WebGLPathTracer } from 'three-gpu-pathtracer';

window.THREE = Object.assign({}, core, { GLTFLoader, OrbitControls, RoomEnvironment, Sky, HDRLoader, RectAreaLightUniformsLib,
  EffectComposer, RenderPass, GTAOPass, UnrealBloomPass, OutputPass, SSRPass, SMAAPass,
  BokehPass, ShaderPass, VignetteShader, WebGLPathTracer });
