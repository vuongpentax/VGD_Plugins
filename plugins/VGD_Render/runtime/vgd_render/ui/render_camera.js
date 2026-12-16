// Điều hướng khung render như D5 (docs.d5render.com/user-guide/view/navigation): hai kiểu Tự do (xoay quanh điểm + bay)
// và Đi bộ (mắt cách sàn, tường chặn). Camera luôn giữ trục đứng (không lật, không nghiêng như D5); góc 2 điểm tụ (F8)
// giữ đường thẳng đứng song song mép khung bằng cách dời ống kính thay vì ngẩng camera.
//   Chuột như D5 (từ 0.20.0-beta.46): chuột trái kéo xoay quanh điểm dưới con trỏ (nhích dưới DRAG_PX thì là bấm chọn,
//   render.js lo); giữ con lăn kéo: dời. Cuộn: tiến / lùi về phía con trỏ; cuộn khi đang giữ W A S D / Q / E
//   hoặc chuột phải: đổi tốc độ (như D5; từ 0.20.0-beta.47 bỏ Alt + cuộn đổi góc mở, góc mở chỉnh ở bảng Camera).
//   Chuột phải kéo: nhìn quanh (đứng yên tại chỗ); giữ chuột phải + cuộn: đổi tốc độ di chuyển (1 đến 200).
//   W A S D: tiến, trái, lùi, phải; Q / E: xuống / lên (Tự do) hay hạ / nâng tầm mắt (Đi bộ). Shift nhanh gấp 4,
//   Space chậm, Shift + Space gấp 2 (như D5 2.9, từ 0.20.0-beta.56). Khóa điều hướng (setLocked): chuột, cuộn, phím
//   không đổi góc (bấm chuột trái vẫn để render.js chọn).
// Không phụ thuộc mô hình: render.js đưa vào hàm dò điểm (pick), dò sàn (groundAt) và dò vật cản (blocked).
// Viết cho Chromium 88 (SketchUp 2022/2023): không dùng cú pháp mới hơn (dev/test_compat.cjs).
(function () {
  'use strict';

  const LIMITS = {
    fov: [15, 120],        // độ, theo chiều dọc như SketchUp
    speed: [1, 200],       // như D5; mét / giây = speed / 10
    eye: [0.8, 2.5],       // mét, tầm mắt Đi bộ (như D5)
    mouse: [0.2, 2],       // hệ số tốc độ chuột
    exposure: [-3, 3],     // EV
    clip: [0, 20]          // mét, mặt cắt gần (0 = tắt)
  };
  const DEFAULTS = { mode: 'free', speed: 30, eye: 1.6, mouse: 1, exposure: 0, clip: 0 };
  const MAX_PITCH = THREE.MathUtils.degToRad(89);
  const LOOK_RATE = 0.004;   // radian mỗi pixel kéo
  const WALK_STEP = 0.4;     // mét: bậc cao nhất bước lên được
  const WALK_RADIUS = 0.25;  // mét: cách tường gần nhất khi đi
  const DRAG_PX = 5;         // điểm ảnh: chuột trái nhích ít hơn thì coi là bấm (chọn), không xoay
  const FAST = 4;        // Shift
  const SLOW = 0.25;     // Space
  const FAST_SLOW = 2;   // Shift + Space

  function clamp(value, range) {
    return Math.min(range[1], Math.max(range[0], value));
  }

  function create(opts) {
    const camera = opts.camera;
    const dom = opts.dom;
    const state = Object.assign({}, DEFAULTS, opts.settings || {}, { yaw: 0, pitch: 0, twoPoint: false, focus: 5 });
    state.speed = clamp(Number(state.speed) || DEFAULTS.speed, LIMITS.speed);
    state.eye = clamp(Number(state.eye) || DEFAULTS.eye, LIMITS.eye);
    state.mouse = clamp(Number(state.mouse) || DEFAULTS.mouse, LIMITS.mouse);
    state.exposure = clamp(Number(state.exposure) || 0, LIMITS.exposure);
    state.clip = clamp(Number(state.clip) || 0, LIMITS.clip);
    if (state.mode !== 'walk') state.mode = 'free';
    const keys = {};
    let drag = null;
    let rightDown = false;
    let locked = false; // khóa điều hướng (không lưu: mở lại cửa sổ thì mở khóa)
    const size = { w: 1, h: 1 };

    function changed() {
      apply();
      if (opts.onChange) opts.onChange();
    }

    function forward(flat) {
      const cp = flat ? 1 : Math.cos(state.pitch);
      return new THREE.Vector3(-Math.sin(state.yaw) * cp, flat ? 0 : Math.sin(state.pitch), -Math.cos(state.yaw) * cp);
    }

    function right() {
      return new THREE.Vector3(Math.cos(state.yaw), 0, -Math.sin(state.yaw));
    }

    // Đặt hướng nhìn của camera. Góc 2 điểm tụ: camera nhìn ngang, phần ngẩng / cúi chuyển thành dời ống kính dọc.
    function apply() {
      const look = forward(state.twoPoint);
      camera.up.set(0, 1, 0);
      camera.lookAt(camera.position.clone().add(look));
      const shift = state.twoPoint ? -Math.tan(state.pitch) / Math.tan(THREE.MathUtils.degToRad(camera.fov) / 2) * size.h / 2 : 0;
      if (Math.abs(shift) > 0.5) camera.setViewOffset(size.w, size.h, 0, shift, size.w, size.h);
      else camera.clearViewOffset();
      camera.updateProjectionMatrix();
      camera.updateMatrixWorld();
    }

    function lookAt(eye, target) {
      camera.position.copy(eye);
      const dir = target.clone().sub(eye);
      const dist = dir.length();
      if (dist < 1e-6) return;
      dir.divideScalar(dist);
      state.yaw = Math.atan2(-dir.x, -dir.z);
      state.pitch = clamp(Math.asin(clamp(dir.y, [-1, 1])), [-MAX_PITCH, MAX_PITCH]);
      state.focus = dist;
      changed();
    }

    function target() {
      return camera.position.clone().add(forward(false).multiplyScalar(state.focus));
    }

    function setSize(w, h) {
      size.w = Math.max(1, w);
      size.h = Math.max(1, h);
      apply();
    }

    // ---- Chuột
    function pointer(event) {
      const rect = dom.getBoundingClientRect();
      return { x: event.clientX - rect.left, y: event.clientY - rect.top, w: rect.width, h: rect.height };
    }

    function pickAt(p) {
      const hit = opts.pick ? opts.pick((p.x / p.w) * 2 - 1, -(p.y / p.h) * 2 + 1) : null;
      return hit || target();
    }

    function onDown(event) {
      if (locked) return; // bấm chuột trái (không kéo) vẫn tới render.js để chọn
      if (event.button === 0) {
        // Chưa xoay ngay: chờ kéo quá DRAG_PX (bấm không kéo là chọn vật liệu / đối tượng).
        drag = { kind: 'orbit', pending: true, sx: event.clientX, sy: event.clientY, x: event.clientX, y: event.clientY, p: pointer(event) };
      } else if (event.button === 1) {
        event.preventDefault();
        const pivot = pickAt(pointer(event));
        drag = { kind: 'pan', x: event.clientX, y: event.clientY, dist: Math.max(pivot.distanceTo(camera.position), 0.1) };
      } else if (event.button === 2) {
        rightDown = true;
        drag = { kind: 'look', x: event.clientX, y: event.clientY };
      } else {
        return;
      }
      dom.setPointerCapture(event.pointerId);
    }

    function onMove(event) {
      if (!drag) return;
      if (drag.pending) {
        if (Math.hypot(event.clientX - drag.sx, event.clientY - drag.sy) < DRAG_PX) return;
        drag.pending = false;
        drag.pivot = pickAt(drag.p);
      }
      const dx = event.clientX - drag.x;
      const dy = event.clientY - drag.y;
      drag.x = event.clientX;
      drag.y = event.clientY;
      const rate = LOOK_RATE * state.mouse;
      if (drag.kind === 'look') {
        state.yaw -= dx * rate;
        state.pitch = clamp(state.pitch - dy * rate, [-MAX_PITCH, MAX_PITCH]);
      } else if (drag.kind === 'orbit') {
        orbit(drag.pivot, -dx * rate * 1.5, -dy * rate * 1.5);
      } else {
        const scale = 2 * drag.dist * Math.tan(THREE.MathUtils.degToRad(camera.fov) / 2) / size.h;
        const up = new THREE.Vector3(0, 1, 0).applyQuaternion(camera.quaternion);
        camera.position.add(right().multiplyScalar(-dx * scale)).add(up.multiplyScalar(dy * scale));
      }
      changed();
    }

    // Xoay quanh điểm: quay vị trí camera quanh trục đứng qua điểm đó, rồi quanh trục ngang của camera.
    function orbit(pivot, dYaw, dPitch) {
      const newPitch = clamp(state.pitch + dPitch, [-MAX_PITCH, MAX_PITCH]);
      const offset = camera.position.clone().sub(pivot);
      offset.applyAxisAngle(right(), newPitch - state.pitch);
      offset.applyAxisAngle(new THREE.Vector3(0, 1, 0), dYaw);
      state.yaw += dYaw;
      state.pitch = newPitch;
      camera.position.copy(pivot).add(offset);
      state.focus = Math.max(offset.length(), 0.1);
    }

    function onUp(event) {
      if (event.button === 2) rightDown = false;
      drag = null;
      if (dom.hasPointerCapture(event.pointerId)) dom.releasePointerCapture(event.pointerId);
    }

    function onWheel(event) {
      event.preventDefault();
      if (locked) return;
      const notch = event.deltaY > 0 ? -1 : 1;
      if (rightDown || moving()) {
        state.speed = clamp(Math.round(state.speed * (notch > 0 ? 1.2 : 1 / 1.2)) + notch, LIMITS.speed);
        if (opts.onSettings) opts.onSettings();
        return;
      }
      const p = pointer(event);
      const hit = pickAt(p);
      const dist = hit.distanceTo(camera.position);
      const step = Math.max(dist * 0.18, 0.05) * notch;
      const dir = hit.clone().sub(camera.position).normalize();
      camera.position.add(dir.multiplyScalar(Math.min(step, dist - 0.05)));
      state.focus = Math.max(state.focus - step, 0.1);
      changed();
    }

    // Đang giữ phím đi (W A S D Q E): cuộn đổi tốc độ như D5.
    function moving() {
      return 'wasdqe'.split('').some((k) => keys[k]);
    }

    function onKey(event, down) {
      if (event.ctrlKey || event.metaKey || event.altKey) return;
      const tag = event.target && event.target.tagName;
      if (down && (tag === 'INPUT' || tag === 'TEXTAREA' || tag === 'SELECT')) return;
      if (down && opts.active && !opts.active()) return; // nhả phím thì luôn nhận, để không kẹt phím
      const key = event.key.length === 1 ? event.key.toLowerCase() : event.key;
      if ('wasdqe '.indexOf(key) >= 0 || key === 'Shift') {
        keys[key] = down;
        if (key === ' ') event.preventDefault();
      } else if (down && key === 'F8') {
        event.preventDefault();
        setTwoPoint(!state.twoPoint);
      } else if (down && key === 'p') {
        setTwoPoint(false);
      }
    }

    const keyDown = (event) => onKey(event, true);
    const keyUp = (event) => onKey(event, false);
    const blur = () => { Object.keys(keys).forEach((k) => { keys[k] = false; }); };
    dom.addEventListener('pointerdown', onDown);
    dom.addEventListener('pointermove', onMove);
    dom.addEventListener('pointerup', onUp);
    dom.addEventListener('wheel', onWheel, { passive: false });
    dom.addEventListener('contextmenu', (event) => event.preventDefault());
    // Pha bắt (capture) trên window: dialog.js chặn phím tắt của sơ đồ lắp ráp khi đang ở Render mà phím vẫn tới đây.
    window.addEventListener('keydown', keyDown, true);
    window.addEventListener('keyup', keyUp, true);
    window.addEventListener('blur', blur);

    // ---- Di chuyển bằng phím (gọi mỗi khung hình). Trả về true nếu camera đã đổi.
    function update(dt) {
      const ahead = (keys.w ? 1 : 0) - (keys.s ? 1 : 0);
      const side = (keys.d ? 1 : 0) - (keys.a ? 1 : 0);
      const lift = (keys.e ? 1 : 0) - (keys.q ? 1 : 0);
      if (locked) return false;
      if (state.mode === 'walk') return walk(dt, ahead, side, lift);
      if (!ahead && !side && !lift) return false;
      const step = speedNow() * dt;
      const move = forward(false).multiplyScalar(ahead).add(right().multiplyScalar(side)).add(new THREE.Vector3(0, lift, 0));
      if (move.lengthSq() < 1e-9) return false;
      camera.position.add(move.normalize().multiplyScalar(step));
      changed();
      return true;
    }

    function speedNow() {
      return (state.speed / 10) * factor();
    }

    // Hệ số tốc độ theo phím đang giữ.
    function factor() {
      if (keys.Shift && keys[' ']) return FAST_SLOW;
      return keys.Shift ? FAST : keys[' '] ? SLOW : 1;
    }

    function setLocked(on) {
      locked = !!on;
      drag = null;
    }

    // Đi bộ: chân bám sàn ngay dưới (bước lên bậc thấp hơn WALK_STEP), tường chặn; Q / E đổi tầm mắt.
    function walk(dt, ahead, side, lift) {
      let moved = false;
      if (lift) {
        state.eye = clamp(state.eye + lift * dt, LIMITS.eye);
        moved = true;
        if (opts.onSettings) opts.onSettings();
      }
      const feet = camera.position.clone();
      feet.y -= state.eye;
      if (ahead || side) {
        const move = forward(true).multiplyScalar(ahead).add(right().multiplyScalar(side));
        const dist = speedNow() * dt;
        const dir = move.normalize();
        const knee = feet.clone();
        knee.y += WALK_STEP + 0.05;
        if (!opts.blocked || !opts.blocked(knee, dir, dist + WALK_RADIUS)) {
          feet.add(dir.multiplyScalar(dist));
          moved = true;
        }
      }
      const ground = opts.groundAt ? opts.groundAt(feet, WALK_STEP) : null;
      if (ground !== null && ground !== undefined && Math.abs(ground - feet.y) > 1e-4) {
        feet.y = ground;
        moved = true;
      }
      if (!moved) return false;
      camera.position.copy(feet).add(new THREE.Vector3(0, state.eye, 0));
      changed();
      return true;
    }

    function setMode(mode) {
      state.mode = mode === 'walk' ? 'walk' : 'free';
      if (state.mode === 'walk') {
        state.pitch = 0;
        update(0.0001);
        changed();
      }
      if (opts.onSettings) opts.onSettings();
    }

    function setTwoPoint(on) {
      state.twoPoint = !!on;
      changed();
      if (opts.onSettings) opts.onSettings();
    }

    // Góc nhìn (fov) là của camera (đổi theo Scene SketchUp), các thông số khác lưu trong state.
    function set(name, value) {
      if (!LIMITS[name] || value === '' || value === null || !isFinite(Number(value))) return false;
      const v = clamp(Number(value), LIMITS[name]);
      if (name === 'fov') camera.fov = v;
      else state[name] = v;
      changed();
      if (opts.onSettings) opts.onSettings();
      return true;
    }

    function dispose() {
      window.removeEventListener('keydown', keyDown, true);
      window.removeEventListener('keyup', keyUp, true);
      window.removeEventListener('blur', blur);
    }

    return {
      lookAt: lookAt,
      target: target,
      setSize: setSize,
      update: update,
      apply: apply,
      setMode: setMode,
      setTwoPoint: setTwoPoint,
      setLocked: setLocked,
      locked: () => locked,
      factor: factor,
      set: set,
      dispose: dispose,
      state: state,
      limits: LIMITS,
      keys: keys,
      // Lưu được (localStorage): chỉ cách điều hướng, không lưu góc nhìn.
      settings: () => ({ mode: state.mode, speed: state.speed, eye: state.eye, mouse: state.mouse, exposure: state.exposure, clip: state.clip })
    };
  }

  window.VGDRenderCamera = { create: create, LIMITS: LIMITS, DEFAULTS: DEFAULTS };
})();
