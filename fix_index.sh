#!/bin/bash
set -e
cd "$HOME/effekseer_test"

cat > index.html <<'EOF'
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width,initial-scale=1,user-scalable=no">
<title>Effekseer Test v2</title>
<style>
  html,body{margin:0;height:100%;background:#111;overflow:hidden;font-family:monospace}
  canvas{display:block;width:100vw;height:100vh}
  #info{position:absolute;top:10px;left:10px;color:#0f0;font-size:12px;
        background:rgba(0,0,0,.7);padding:6px 8px;border-radius:4px;z-index:10;
        max-width:90vw;white-space:pre-wrap}
  #info.err{color:#f66}
  #tap{position:absolute;inset:0;display:flex;align-items:center;justify-content:center;
       background:rgba(0,0,0,.55);color:#0f0;font-size:22px;z-index:20;cursor:pointer}
</style>
</head>
<body>
<div id="info">Initializing...</div>
<div id="tap">TAP TO START</div>
<canvas id="canvas"></canvas>
<script src="libs/three.min.js"></script>
<script src="libs/effekseer_asmjs.js"></script>
<script>
(function(){
  const info = document.getElementById('info');
  const canvas = document.getElementById('canvas');
  const tap = document.getElementById('tap');

  function log(msg){ console.log('[eff]', msg); info.textContent = msg; }
  function fail(msg){ console.error('[eff] FAIL:', msg); info.textContent = '❌ ' + msg; info.classList.add('err'); }

  window.addEventListener('error', e => fail('JS error: ' + (e.message || e.error)));
  window.addEventListener('unhandledrejection', e => fail('Promise: ' + e.reason));

  if (typeof THREE === 'undefined') return fail('Three.js missing');
  if (typeof effekseer === 'undefined') return fail('effekseer missing');

  let renderer;
  try {
    renderer = new THREE.WebGLRenderer({canvas, antialias:true});
  } catch(e){ return fail('WebGL: ' + e.message); }
  renderer.setPixelRatio(window.devicePixelRatio || 1);
  renderer.setSize(window.innerWidth, window.innerHeight);
  renderer.setClearColor(0x111111);

  const scene = new THREE.Scene();
  const camera = new THREE.PerspectiveCamera(45, window.innerWidth/window.innerHeight, 0.1, 1000);
  camera.position.set(0,5,20);
  camera.lookAt(0,0,0);
  scene.add(new THREE.GridHelper(30,30,0x888888,0x444444));
  scene.add(new THREE.AxesHelper(5));
  const clock = new THREE.Clock();

  let context;
  try {
    context = effekseer.createContext();
    context.init(renderer.getContext());
  } catch(e){ return fail('Effekseer init: ' + e.message); }

  if (typeof context.setRestorationOfStatesFlag === 'function') {
    try { context.setRestorationOfStatesFlag(false); } catch(e){}
  }
  if (typeof context.setSoundEnabled === 'function') {
    try { context.setSoundEnabled(false); } catch(e){}
  }

  // No-sound sample to avoid audio autoplay stall
  const EFFECT_URL = 'Resources/Simple_Sprite_FixedYAxis.efk';
  let effectObj = null, handle = null;

  function startEffect(){
    tap.style.display = 'none';
    log('Loading ' + EFFECT_URL + ' ...');
    try {
      effectObj = context.loadEffect(EFFECT_URL, 1.0, function(){
        log('Loaded — playing...');
        try {
          if (effectObj) handle = context.play(effectObj);
          else handle = context.play();
        } catch(e1){
          console.warn('play(effectObj) failed:', e1);
          try { handle = context.play(); } catch(e2){ return fail('play failed: ' + e2.message); }
        }
        try {
          if (handle && typeof handle.setLocation === 'function') handle.setLocation(0,0,0);
        } catch(e){ console.warn('setLocation failed:', e); }
        log('✅ Effect playing');
      }, function(err){
        fail('loadEffect error: ' + err);
      });
    } catch(e){ fail('loadEffect threw: ' + e.message); }
  }

  let animErrShown = false;
  function animate(){
    requestAnimationFrame(animate);
    try {
      const dt = clock.getDelta();
      if (typeof context.update === 'function') context.update(dt * 60.0);
      renderer.render(scene, camera);
      if (typeof context.setProjectionMatrix === 'function') context.setProjectionMatrix(camera.projectionMatrix.elements);
      if (typeof context.setCameraMatrix === 'function') context.setCameraMatrix(camera.matrixWorldInverse.elements);
      if (typeof context.draw === 'function') context.draw();
      if (typeof renderer.resetState === 'function') renderer.resetState();
    } catch(e){
      if (!animErrShown){ animErrShown = true; fail('animate: ' + e.message); }
    }
  }
  animate();

  tap.addEventListener('click', function(){
    try {
      const AC = window.AudioContext || window.webkitAudioContext;
      if (AC) { const ac = new AC(); if (ac.state === 'suspended') ac.resume(); }
    } catch(e){}
    startEffect();
  });

  window.addEventListener('resize', function(){
    camera.aspect = window.innerWidth/window.innerHeight;
    camera.updateProjectionMatrix();
    renderer.setSize(window.innerWidth, window.innerHeight);
  });
})();
</script>
</body>
</html>
EOF

echo "✅ index.html rewritten"
