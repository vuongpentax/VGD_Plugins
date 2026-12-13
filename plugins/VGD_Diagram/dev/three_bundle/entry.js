// Gom three.js và các phần mở rộng VGD Diagram cần thành MỘT file chạy được bằng <script> (biến toàn cục THREE).
// HtmlDialog mở trang bằng file://, Chromium chặn nạp ES module từ file:// nên không dùng import trực tiếp được.
import * as core from 'three';
import { GLTFLoader } from 'three/addons/loaders/GLTFLoader.js';
import { OrbitControls } from 'three/addons/controls/OrbitControls.js';
import { RoomEnvironment } from 'three/addons/environments/RoomEnvironment.js';

window.THREE = Object.assign({}, core, { GLTFLoader, OrbitControls, RoomEnvironment });
