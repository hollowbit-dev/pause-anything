// Live demo for hollowbit.dev/pause-anything: a little runner you can freeze. The ice is the app's own shader.
(() => {
  const root = document.querySelector('[data-pause-demo]'); if (!root) return;
  const game = root.querySelector('.pd-game'), ice = root.querySelector('.pd-ice'), hint = root.querySelector('.pd-hint');
  const g = game.getContext('2d'), gl = ice.getContext('webgl', { premultipliedAlpha: true, preserveDrawingBuffer: true, antialias: false });
  const calm = matchMedia('(prefers-reduced-motion: reduce)').matches;
  let W = 0, H = 0, dpr = 1, frozen = false, visible = false, raf = 0, last = 0, iceT = -1, cracking = false, U = {};
  const S = { x: 0, y: 0, vy: 0, t: 0, score: 0, rocks: [] };

  const FS = `precision highp float; uniform vec2 size; uniform float grow, crack, seed;
  vec2 h2(vec2 p){p=vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3)));return fract(sin(p)*43758.5453);}
  float n(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h2(i).x,h2(i+vec2(1,0)).x,f.x),mix(h2(i+vec2(0,1)).x,h2(i+vec2(1,1)).x,f.x),f.y);}
  float fbm(vec2 p){float a=.5,s=0.;for(int i=0;i<4;i++){s+=a*n(p);p=mat2(1.6,1.2,-1.2,1.6)*p;a*=.5;}return s;}
  vec3 vor(vec2 p){vec2 i=floor(p),f=fract(p);float d1=8.,d2=8.,id=0.;for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){vec2 c=vec2(x,y),o=h2(i+c);float d=length(c+o-f);if(d<d1){d2=d1;d1=d;id=h2(i+c+7.).x;}else if(d<d2)d2=d;}return vec3(d1,d2-d1,id);}
  void main(){vec2 px=gl_FragCoord.xy*size/RES,e=min(px,size-px);float edge=min(e.x,e.y)/(.5*min(size.x,size.y));
  vec2 q=px/95.+seed;float w=fbm(q*1.3);vec3 c1=vor(q*1.5+w*1.6),c2=vor(q*5.+w*2.5);
  float nd=pow(1.-smoothstep(0.,.22,c1.y),2.)*.8+pow(1.-smoothstep(0.,.2,c2.y),3.)*.4;
  float fr=grow*1.35-edge-(fbm(q*2.2)-.5)*.55,cover=smoothstep(0.,.16,fr),rim=smoothstep(0.,.04,fr)*(1.-smoothstep(.04,.2,fr))*(1.-grow);
  float th=mix(.2,.86,pow(clamp(1.-edge*1.15,0.,1.),1.7)),a=cover*clamp(th*(.62+.5*fbm(q*3.5))+nd*.3*(1.-edge*.55),0.,1.);
  vec3 col=mix(vec3(.46,.7,.9),vec3(.93,.98,1.),clamp(nd*.75+fbm(q*4.)*.5,0.,1.));a=max(a,rim*.8);col=mix(col,vec3(1.),rim);
  if(crack>0.){vec3 s=vor(px/110.+seed*3.);float r=length(px-size*.5)/length(size*.5),hit=smoothstep(0.,.08,crack*2.6-r),l=(1.-smoothstep(0.,.035,s.y))*hit,gone=smoothstep(0.,.22,crack*1.5-.3-r*.35-s.z*.45);a=mix(a,1.,l*.9)*(1.-gone);col=mix(col,vec3(1.),l);}
  gl_FragColor=vec4(col*a,a);}`.replace('RES', 'res').replace('uniform vec2 size;', 'uniform vec2 size, res;');
  if (gl) {
    const sh = (t, s) => { const x = gl.createShader(t); gl.shaderSource(x, s); gl.compileShader(x); if (!gl.getShaderParameter(x, gl.COMPILE_STATUS)) console.error(gl.getShaderInfoLog(x)); return x; };
    const p = gl.createProgram(); gl.attachShader(p, sh(gl.VERTEX_SHADER, 'attribute vec2 p;void main(){gl_Position=vec4(p,0,1);}')); gl.attachShader(p, sh(gl.FRAGMENT_SHADER, FS)); gl.linkProgram(p); gl.useProgram(p);
    gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer()); gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 3, -1, -1, 3]), gl.STATIC_DRAW);
    gl.enableVertexAttribArray(0); gl.bindAttribLocation(p, 0, 'p'); gl.vertexAttribPointer(gl.getAttribLocation(p, 'p'), 2, gl.FLOAT, false, 0, 0);
    for (const k of ['size', 'res', 'grow', 'crack', 'seed']) U[k] = gl.getUniformLocation(p, k);
  }
  const drawIce = (grow, crack) => { if (!gl) { ice.style.background = grow ? 'rgba(150,200,240,.5)' : ''; return; }
    gl.viewport(0, 0, ice.width, ice.height); gl.uniform2f(U.size, W, H); gl.uniform2f(U.res, ice.width, ice.height); gl.uniform1f(U.grow, grow); gl.uniform1f(U.crack, crack); gl.uniform1f(U.seed, S.seed || 3); gl.drawArrays(gl.TRIANGLES, 0, 3); };
  const clearIce = () => { if (gl) { gl.clearColor(0, 0, 0, 0); gl.clear(gl.COLOR_BUFFER_BIT); } else drawIce(0, 0); };

  function size() { W = root.clientWidth; H = root.clientHeight; dpr = Math.min(devicePixelRatio || 1, 2);
    game.width = W * dpr; game.height = H * dpr; const k = Math.min(dpr, 1.25); ice.width = W * k; ice.height = H * k; draw(); if (frozen) drawIce(1, 0); }
  const G = () => 2100 * Math.max(.3, H / 560);
  const K = () => Math.max(.4, Math.min(1, W / 1000));      // everything scales with the stage
  function step(dt) { S.t += dt; const ground = H * .78, speed = W * .42;
    if (!S.rocks.length || S.rocks[S.rocks.length - 1].x < W * .55) S.rocks.push({ x: W + 40, w: (18 + Math.random() * 22) * K(), h: (26 + Math.random() * 34) * K() });
    for (const r of S.rocks) r.x -= speed * dt; S.rocks = S.rocks.filter((r) => r.x > -60);
    const near = S.rocks.find((r) => r.x + r.w > W * .22 - 16 * K()); if (S.y === 0 && near && near.x - W * .22 < speed * .16 + 16 * K()) S.vy = Math.sqrt(2 * G() * (H * .24));
    if (S.y > 0 || S.vy > 0) { S.y += S.vy * dt; S.vy -= G() * dt; if (S.y <= 0) { S.y = 0; S.vy = 0; } } S.score += dt * 60; S.g = ground; }
  function draw() { g.setTransform(dpr, 0, 0, dpr, 0, 0); const gy = H * .78, sky = g.createLinearGradient(0, 0, 0, H); sky.addColorStop(0, '#1c1533'); sky.addColorStop(.78, '#53306a'); sky.addColorStop(.781, '#17122a'); g.fillStyle = sky; g.fillRect(0, 0, W, H);
    g.fillStyle = '#ffb47a'; g.beginPath(); g.arc(W * .74, H * .4, H * .13, 0, 7); g.fill();
    for (const [k, c, h] of [[.06, '#402a5e', .2], [.16, '#2c2049', .12]]) { g.fillStyle = c; for (let i = -1; i < 9; i++) { const b = W * .2, x = i * b - ((S.t * W * k) % b), u = h * H * (.7 + .3 * Math.sin((Math.floor(S.t * W * k / b) + i) * 2.4)); g.fillRect(x, gy - u, b * .72, u); } }
    g.fillStyle = '#ff5f7a'; for (const r of S.rocks) g.fillRect(r.x, gy - r.h, r.w, r.h);
    const px = W * .22, s = 30 * K(); g.save(); g.translate(px, gy - S.y - s / 2); g.rotate(S.y > 0 ? S.t * 7 : 0); g.fillStyle = '#ffe9a8'; g.fillRect(-s / 2, -s / 2, s, s); g.restore();
    g.fillStyle = '#fff'; g.font = '600 18px ui-monospace, Menlo, monospace'; g.fillText(String(Math.floor(S.score)).padStart(5, '0'), 22, 36); }
  function frame(now) { raf = 0; const dt = Math.min(.033, (now - (last || now)) / 1000); last = now;
    if (!frozen && live()) { step(dt); draw(); }
    if (iceT >= 0) { const t = (now - iceT) / 1000;
      if (cracking) { const c = Math.min(1, t / .6); drawIce(1, Math.max(.001, c)); if (c >= 1) { iceT = -1; cracking = false; clearIce(); } }
      else { const x = Math.min(1, t / .9); drawIce(1 - Math.pow(1 - x, 3), 0); if (x >= 1) iceT = -1; } }
    if ((live() && !frozen && !calm) || iceT >= 0) raf = requestAnimationFrame(frame); }
  // On the home page it's one of several demos: don't run while another one is showing.
  const live = () => visible && !root.closest('[hidden]');
  const run = () => { if (!raf) { last = 0; raf = requestAnimationFrame(frame); } };
  function toggle() { frozen = !frozen; root.classList.toggle('is-frozen', frozen); root.setAttribute('aria-pressed', frozen); hint.textContent = frozen ? root.dataset.resume : root.dataset.pause;
    if (frozen) { S.seed = Math.random() * 60; cracking = false; } else cracking = true;
    if (calm) { frozen ? drawIce(1, 0) : clearIce(); cracking = false; return; }
    iceT = performance.now(); run(); }
  root.pauseDemo = {
    start: run,
    set(on, instant) {
      if (instant) { frozen = on; iceT = -1; cracking = false; root.classList.toggle('is-frozen', on); root.setAttribute('aria-pressed', on); hint.textContent = on ? root.dataset.resume : root.dataset.pause; on ? drawIce(1, 0) : clearIce(); run(); } else if (on !== frozen) toggle();
    },
  };
  root.addEventListener('click', toggle);
  root.addEventListener('keydown', (e) => { if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); toggle(); } });
  new IntersectionObserver(([e]) => { visible = e.isIntersecting; if (visible) run(); }, { threshold: .2 }).observe(root);
  new ResizeObserver(size).observe(root); size(); for (let i = 0; i < 60; i++) step(.03); draw(); hint.textContent = root.dataset.pause;
})();
