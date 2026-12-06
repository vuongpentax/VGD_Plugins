// Layout: draws a scene's model into its viewport with an orthographic camera at the exact paper scale.
// One shared WebGL renderer; each viewport has its own 2D canvas. Needs THREE (vendor/three.min.js) and VGDOrtho.
(function (root) {
  'use strict';
  var renderer = null, failed = false, built = {}, onTexture = function () {};

  function ensureRenderer() {
    if (renderer || failed) return renderer;
    try {
      renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true, preserveDrawingBuffer: true });
      renderer.setClearColor(0xffffff, 0);
    } catch (error) { failed = true; renderer = null; }
    return renderer;
  }

  // Meshes of one geometry (cached by its key): a flat-shaded mesh per material plus thin edges.
  function build(key, data) {
    if (built[key]) return built[key];
    var group = new THREE.Group();
    var materials = data.materials.map(function (entry) {
      var material = new THREE.MeshLambertMaterial({ color: new THREE.Color(entry.color[0] / 255, entry.color[1] / 255, entry.color[2] / 255), side: THREE.DoubleSide, transparent: entry.alpha < 1, opacity: entry.alpha });
      if (entry.texture) {
        var image = new Image();
        image.onload = function () { var texture = new THREE.Texture(image); texture.wrapS = texture.wrapT = THREE.RepeatWrapping; texture.needsUpdate = true; material.map = texture; material.color.set(0xffffff); material.needsUpdate = true; onTexture(); };
        image.src = entry.texture;
      }
      return material;
    });
    var plain = new THREE.MeshLambertMaterial({ color: 0xdddddd, side: THREE.DoubleSide });
    data.parts.forEach(function (part) {
      var count = part.positions.length / 3, mats = part.mats || [];
      var order = {}; for (var t = 0; t < count / 3; t += 1) { var m = mats.length ? mats[t] : -1; (order[m] = order[m] || []).push(t); }
      Object.keys(order).forEach(function (m) {
        var triangles = order[m], positions = new Float32Array(triangles.length * 9), uvs = part.uvs ? new Float32Array(triangles.length * 6) : null;
        triangles.forEach(function (tri, i) {
          for (var v = 0; v < 9; v += 1) positions[i * 9 + v] = part.positions[tri * 9 + v];
          if (uvs) for (var w = 0; w < 6; w += 1) uvs[i * 6 + w] = part.uvs[tri * 6 + w];
        });
        var geometry = new THREE.BufferGeometry();
        geometry.setAttribute('position', new THREE.BufferAttribute(positions, 3));
        if (uvs) geometry.setAttribute('uv', new THREE.BufferAttribute(uvs, 2));
        geometry.computeVertexNormals();
        group.add(new THREE.Mesh(geometry, Number(m) >= 0 ? materials[Number(m)] : plain));
        group.add(new THREE.LineSegments(new THREE.EdgesGeometry(geometry, 30), new THREE.LineBasicMaterial({ color: 0x112233 })));
      });
    });
    built[key] = group;
    return group;
  }

  // Draws `data` for viewport `entry` (paper mm, scale) as seen by `camera` ({eye, target, up}) into `canvas`.
  // Returns false when nothing could be drawn (no WebGL, no geometry): the caller keeps its plain frame.
  function draw(canvas, entry, view, key, data) {
    if (!data || !data.bounds || !data.parts.length) return false;
    return render(canvas, VGDOrtho.cameraSetup(view.camera, data.bounds, entry), key, data);
  }

  // The whole model fitted into the canvas (scene thumbnails, no paper scale).
  function drawFit(canvas, view, key, data) {
    if (!data || !data.bounds || !data.parts.length) return false;
    return render(canvas, VGDOrtho.fitSetup(view.camera, data.bounds, canvas.width / canvas.height), key, data);
  }

  function render(canvas, setup, key, data) {
    var gl = ensureRenderer();
    if (!gl) return false;
    var camera = new THREE.OrthographicCamera(-setup.halfWidth, setup.halfWidth, setup.halfHeight, -setup.halfHeight, setup.near, setup.far);
    camera.position.set(setup.position[0], setup.position[1], setup.position[2]);
    camera.up.set(setup.up[0], setup.up[1], setup.up[2]);
    camera.lookAt(setup.target[0], setup.target[1], setup.target[2]);
    var scene = new THREE.Scene();
    scene.add(new THREE.AmbientLight(0xffffff, 0.65));
    var light = new THREE.DirectionalLight(0xffffff, 0.55); light.position.set(setup.position[0] + 800, setup.position[1] - 400, setup.position[2] + 1500); scene.add(light);
    scene.add(build(key, data));
    gl.setSize(canvas.width, canvas.height, false);
    gl.render(scene, camera);
    canvas.getContext('2d').drawImage(gl.domElement, 0, 0, canvas.width, canvas.height);
    return true;
  }

  root.VGDViewer = { draw: draw, drawFit: drawFit, available: function () { return !!ensureRenderer(); }, onTexture: function (fn) { onTexture = fn; }, clear: function () { built = {}; } };
})(typeof self !== 'undefined' ? self : this);
