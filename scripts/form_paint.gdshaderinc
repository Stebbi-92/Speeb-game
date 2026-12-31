// The paint of a form drawn in code (SculptForm): ash hide, bone, tar and the rest, from where each point sits
// on the form at rest (so the pattern rides with the skin as it bends). The art bible's three layers: the
// material, its value break-up, its wear; with shading baked into the hollows (CUSTOM1.w) and dust low down.
// Fine patterns fade as they shrink below a pixel, and the bump fades sooner, so far forms stay clean.
// Kept in step with the preview page (Code-drawn forms for Brelm).
// mat: 0 ash hide (tinted by the kind's hide), 1 bone, 2 tar, 3 eye (the land's warning hue), 4 rope, 5 wood, 6 iron,
// 7 claws and teeth, 8 gold leaf, 9 cloth (coarse linen, ragged and ash-grey, dyed by cloth), 10 leather, 11 skin

uniform vec3 warn : source_color = vec3(0.88, 0.46, 0.18);
uniform float heat = 0.0;   // how much of the fire shows through its cracks (a Cinder Mote is mostly fire)
uniform float grain = 1.0;  // how fine the paint is laid against the form's own size (small forms paint finer)
uniform vec3 cloth = vec3(1.0);
uniform float dye_from = 0.0;    // (people) below this the cloth is undyed: the trousers under a coat  // the dye in a person's cloth (the Unlit Gunman's rust, the Blade's ochre)
uniform vec3 fur_dark : source_color = vec3(0.3, 0.27, 0.24);   // (beasts) the fur's dark: its back, its markings
uniform vec3 fur_pale : source_color = vec3(0.85, 0.82, 0.76);   // and its pale: the belly, the throat, the tips
uniform float fur_spots = 0.0;   // how marked it is: spots (a lynx's faint ones), from none to bold
uniform float fur_rings = 0.0;   // rings on its tail (a dune cat's), so many a metre of tail
uniform float fur_tail = -99.0;  // where its tail begins (behind this, in its own length)
uniform float dust_k = 1.0;   // how high the ash dust climbs, against the usual (a crab is all "low down")
uniform vec3 flesh = vec3(1.0);   // the skin's tint (a drowned child's hands, grey with the tar)
uniform float pupil = 0.0;   // (forms) a slit of a pupil in each glowing eye, turned always to whoever looks at it
uniform vec3 hide = vec3(1.0);   // the hide's colour against the Ash Plains' charred grey (a Dune Lurker's is red sand)
// (people) how far one of a kind may differ from the next: its cloth's shade, its leather, its skin, its build;
// and which of the pieces drawn on its kind it wears (SculptFolk.P_*: tagged in the material as + 16 * piece)
uniform float vary = 0.0;
uniform int pieces = 0;    // the pieces shown where no one has said (a mask, by piece)
// its own look: x its seed (0..1), y the mask of its pieces + 1 (0: the kind's own), z its girth (-1..1), w its
// own dye where it has one (a townsman's coat, from his town's dyes: SculptFolk.pack_dye), packed as 1 + 5 bits each
varying vec4 v_own;
vec3 own_cloth() {
	if (v_own.w < 0.5) return cloth;
	int q = int(v_own.w - 0.5);
	return vec3(float(q & 31), float((q >> 5) & 31), float((q >> 10) & 31)) / 31.0 * 2.0;
}
varying vec3 v_rest;
varying vec3 v_rest_n;
varying float v_mat;
// each material as its own weight, so where two meet the paint passes from one to the other and never through
// the materials numbered between them (hide to cloth went by way of bone, tar and a glowing eye)
varying vec4 v_oh0;
varying vec4 v_oh1;
varying vec4 v_oh2;
varying vec4 v_oh3;

vec4 oh_of(float m, int base) {
	int i = int(m + 0.5) - base;
	return vec4(float(i == 0), float(i == 1), float(i == 2), float(i == 3));
}
// Takes the piece out of a vertex's material; a piece not worn is drawn to a point, and so not at all.
float own_piece(float w, vec4 own, inout vec3 vtx) {
	float pc = floor(w / 16.0);
	int mask = own.y > 0.5 ? int(own.y + 0.5) - 1 : pieces;
	if (pc > 0.5 && (mask & (1 << int(pc))) == 0) vtx = vec3(0.0);
	return w - pc * 16.0;
}
// a little more or less about the middle: the belly, the chest and the hips (not the arms, nor the head)
vec3 own_girth(vec3 r_p, vec3 r_n, float g) {
	float trunk = smoothstep(0.82, 0.98, r_p.y) * (1.0 - smoothstep(1.32, 1.48, r_p.y)) * (1.0 - smoothstep(0.14, 0.2, abs(r_p.x)));
	return r_n * vary * g * 0.03 * trunk * (0.55 + 0.45 * smoothstep(-0.05, 0.1, r_p.z));
}
#define SET_MAT(m) v_mat = m; v_oh0 = oh_of(m, 0); v_oh1 = oh_of(m, 4); v_oh2 = oh_of(m, 8); v_oh3 = oh_of(m, 12);
varying float v_occ;

float h3(vec3 p){p=fract(p*0.3183099+0.1);p*=17.0;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}
float vn(vec3 x){vec3 i=floor(x);vec3 f=fract(x);f=f*f*(3.0-2.0*f);
return mix(mix(mix(h3(i),h3(i+vec3(1,0,0)),f.x),mix(h3(i+vec3(0,1,0)),h3(i+vec3(1,1,0)),f.x),f.y),
mix(mix(h3(i+vec3(0,0,1)),h3(i+vec3(1,0,1)),f.x),mix(h3(i+vec3(0,1,1)),h3(i+vec3(1,1,1)),f.x),f.y),f.z);}
vec2 worley(vec3 p){ vec3 i=floor(p), f=fract(p); float d1=8.0, d2=8.0;
 for(int x=-1;x<=1;x++) for(int y=-1;y<=1;y++) for(int z=-1;z<=1;z++){ vec3 g=vec3(float(x),float(y),float(z));
  vec3 c=i+g; vec3 o=vec3(h3(c),h3(c+17.13),h3(c+31.71)); vec3 r=g+o-f; float d=dot(r,r);
  if(d<d1){d2=d1;d1=d;} else if(d<d2){d2=d;} }
 return sqrt(vec2(d1,d2)); }
float fbm(vec3 p){float a=0.5,s=0.0;for(int i=0;i<4;i++){s+=a*vn(p);p=p*2.03+vec3(1.7,9.2,3.1);a*=0.5;}return s;}
float own_h(float k) { return h3(vec3(v_own.x * 97.31 + k * 7.17, k * 3.71 + 0.5, v_own.x * 13.7 - k)); }
vec3 my_bump(vec3 surf_pos, vec3 surf_norm, vec2 dHdxy, float faceDir){
 vec3 vSigmaX=normalize(dFdx(surf_pos)); vec3 vSigmaY=normalize(dFdy(surf_pos)); vec3 vN=surf_norm;
 vec3 R1=cross(vSigmaY,vN); vec3 R2=cross(vN,vSigmaX); float fDet=dot(vSigmaX,R1)*faceDir;
 vec3 vGrad=sign(fDet)*(dHdxy.x*R1+dHdxy.y*R2); return normalize(abs(fDet)*surf_norm-vGrad);}

void paint(vec3 r_p, vec3 r_n, float r_m, float r_o, out vec3 pAlb, out vec3 pEm, out float pRough, out float pMetal, out float pH){
 vec3 p = r_p * grain; vec3 n = normalize(r_n);  float px = length(fwidth(p)) + 1e-5;           // how big a pixel is here: fine patterns fade as they shrink
  float f30 = (1.0 - smoothstep(0.2, 0.5, px*(30.0))), f80 = (1.0 - smoothstep(0.2, 0.5, px*(80.0))), f200 = (1.0 - smoothstep(0.2, 0.5, px*(200.0)));
 // the bump needs coarser fading than the colour, or the slope breaks into blocks of pixels
 float b30 = (1.0 - smoothstep(0.06, 0.16, px*(30.0))), b80 = (1.0 - smoothstep(0.06, 0.16, px*(80.0))), b200 = (1.0 - smoothstep(0.06, 0.16, px*(200.0))), b11 = (1.0 - smoothstep(0.06, 0.16, px*(11.0)));
 float occ = r_o;
 float top = clamp(n.y*0.5+0.5, 0.0, 1.0);
 // the two materials that meet here, and a ragged, torn edge between them, never the mesh's own
 float w[16] = float[16](v_oh0.x, v_oh0.y, v_oh0.z, v_oh0.w, v_oh1.x, v_oh1.y, v_oh1.z, v_oh1.w, v_oh2.x, v_oh2.y, v_oh2.z, v_oh2.w,
  v_oh3.x, v_oh3.y, v_oh3.z, v_oh3.w);
 int b1 = 0; int b2 = 1;
 if (w[1] > w[0]) { b1 = 1; b2 = 0; }
 for (int i = 2; i < 16; i++) { if (w[i] > w[b1]) { b2 = b1; b1 = i; } else if (w[i] > w[b2]) { b2 = i; } }
 float tb = w[b2] / max(w[b1] + w[b2], 1e-4);
 float m = float(b1);
 // (smooth, warped noise: the high, blocky noise made the edge a staircase of pixels)
 float edge_t = tb + (fbm(p*9.0 + fbm(p*4.0)*1.5) - 0.5)*1.25 + (fbm(p*38.0) - 0.5)*0.3*f80;
 if (tb > 0.002 && edge_t > 0.5) { m = float(b2); }
 // a rim where two meet: the one lifted over the other, its edge caught with grime
 float seam_e = tb > 0.002 ? (1.0 - smoothstep(0.0, 0.06, abs(edge_t - 0.5))) * f30 : 0.0;
 pEm = vec3(0); pMetal = 0.0; pH = 0.0;
 vec3 flatC;
 if (m < 0.5) {            // ash hide
  flatC = vec3(0.24,0.21,0.19);
  float nn = fbm(p*6.0);
  float br = vn(p*14.0 + fbm(p*3.0)*2.5);
  br = mix(br, floor(br*4.0)/4.0, 0.6);           // dabs of paint, not smooth noise
  vec3 c = mix(vec3(0.15,0.13,0.12), vec3(0.30,0.26,0.23), nn);
  c = mix(c, vec3(0.38,0.29,0.22), smoothstep(0.55,0.8,fbm(p*2.3+5.0))*0.8);
  c *= 0.85 + 0.3*br;
  // charred, cracked hide: plates parted by creases, finer creases inside them, ash crust on the plates
  vec3 wp = p*vec3(22.0, 30.0, 22.0) + vec3(fbm(p*5.0), fbm(p*5.0+3.1), fbm(p*5.0+7.3))*2.2;
  vec2 w1 = worley(wp);
  // the plates crack apart only in places, broad bare stretches between (an even tiling read as a pattern)
  float plated = smoothstep(0.42, 0.66, fbm(p*2.6 + 17.0));
  float crease = (1.0 - smoothstep(0.0, 0.05 + 0.08*vn(p*9.0), w1.y - w1.x))*f30*mix(0.08, 1.0, plated);
  // folds of loose skin across the limbs, the hide gathered and creased where it bends
  float fold = 1.0 - abs(2.0*vn(vec3(p.x*9.0, p.y*48.0, p.z*9.0) + fbm(p*3.0)*1.8) - 1.0);
  float folds = smoothstep(0.78, 0.97, fold)*(1.0 - plated*0.7)*f80;
  float dome = (1.0 - smoothstep(0.0, 0.9, w1.x))*f30;
  vec2 w2 = worley(p*75.0 + fbm(p*12.0)*1.2);
  float crease2 = (1.0 - smoothstep(0.0, 0.07, w2.y - w2.x))*f80;
  float crust = smoothstep(0.38, 0.7, fbm(p*9.0 + 2.0)) * smoothstep(-0.2, 0.7, n.y);
  float pore = smoothstep(0.8, 0.92, vn(p*220.0))*f200;
  c *= 0.82 + 0.36*vn(wp*0.7);   // each plate its own tone
  c = mix(c, vec3(0.55,0.5,0.44), crust*(0.4 + 0.6*dome)*0.6);
  c *= 1.0 - crease*0.55 - crease2*0.22*plated - pore*0.2 - folds*0.35;
  float flake = crust*dome;
  float fleck = step(0.94, vn(p*70.0))*f80;
  c = mix(c, vec3(0.6,0.56,0.5), fleck*0.6);
  float r = 1.0 - abs(2.0*vn(p*11.0 + fbm(p*3.0)*1.6) - 1.0);
  float up = mix(smoothstep(-0.1, 0.6, n.y), 1.0, heat);
  float crack = smoothstep(0.935 - heat*0.2, 0.985 - heat*0.12, r) * up;
  float rim = smoothstep(0.88 - heat*0.25, 0.935 - heat*0.2, r)*(1.0-crack) * up;
  // and a little of it along the plates' own creases, in hot patches
  float hot = smoothstep(0.55 - heat*0.3, 0.7 - heat*0.25, fbm(p*3.4 + 41.0)) * up;
  rim = max(rim, (1.0 - smoothstep(0.0, 0.05 + heat*0.04, w1.y - w1.x)) * hot * f30 * (1.0 - crack));
  c *= hide;
  c = mix(c, vec3(0.07,0.03,0.02), crack);
  c = mix(c, vec3(0.42,0.2,0.1), rim*0.5);         // scorched edges round each crack
  float flick = 0.75 + 0.25*vn(vec3(p.xz*9.0, TIME*1.5));
  pEm = warn * crack * (1.4 + 0.8*sin(TIME*2.3 + p.z*7.0 + p.x*5.0)) * flick * (1.0 + heat) + warn*rim*(0.12 + heat*0.5);
  pH = br*0.25 + dome*0.6*b30*plated - crease*0.9*b30 - crease2*0.35*b80*plated + flake*0.3*b30 - pore*0.3*b200 - crack*1.4*b11 - folds*0.6*b80;
  pRough = 0.92 - nn*0.12 - flake*0.1;
  pAlb = c;
 } else if (m < 1.5) {     // bone
  flatC = vec3(0.78,0.73,0.62);
  float nn = fbm(p*5.0);
  vec3 c = mix(vec3(0.8,0.76,0.66), vec3(0.56,0.48,0.34), smoothstep(0.3, 0.75, nn));
  c = mix(c, vec3(0.74,0.62,0.4), smoothstep(0.45,0.75,fbm(p*7.0+5.0))*0.45);   // yellowed
  c = mix(c, vec3(0.36,0.29,0.21), smoothstep(0.5,0.8,fbm(p*3.0+2.0))*0.6);
  float lines = sin(dot(p, vec3(13.0,55.0,21.0)) + fbm(p*4.0)*7.0)*0.5+0.5;
  float fine = sin(dot(p, vec3(40.0,170.0,60.0)) + fbm(p*9.0)*5.0)*0.5+0.5;
  c *= 1.0 - lines*0.14*f80 - fine*0.1*f200;
  vec2 wp = worley(p*48.0);
  float pit = (1.0 - smoothstep(0.0, 0.28, wp.x)) * smoothstep(0.45, 0.65, fbm(p*6.0+4.0)) * f80;   // porous where worn
  float pore = smoothstep(0.7, 0.85, vn(p*180.0))*f200;
  vec2 wc = worley(p*7.0 + fbm(p*4.0)*0.8);
  float hair = (1.0 - smoothstep(0.0, 0.025, wc.y - wc.x)) * smoothstep(0.55, 0.7, fbm(p*3.0+9.0)) * f80;   // a few hairline cracks
  c *= 1.0 - pit*0.45 - pore*0.2 - hair*0.6;
  float stain = smoothstep(0.62, 0.9, fbm(p*14.0+7.0))*f30;
  c = mix(c, vec3(0.32,0.26,0.2), stain*0.35);
  pH = -pit*0.9*b30 - pore*0.3*b200 - hair*0.8*b80 + fbm(p*20.0)*0.3*b30 + lines*0.15*b80 + fine*0.08*b200;
  pRough = 0.5 + nn*0.25 + pit*0.2 + pore*0.1;
  pAlb = c;
 } else if (m < 2.5) {     // tar, wet
  flatC = vec3(0.06,0.05,0.04);
  float nn = fbm(p*4.0);
  vec3 c = mix(vec3(0.025,0.02,0.016), vec3(0.11,0.075,0.05), nn);
  float drip = vn(vec3(p.x*22.0, p.y*2.5 + TIME*0.15, p.z*22.0));
  float runs = vn(vec3(p.x*70.0, p.y*6.0 + TIME*0.25, p.z*70.0))*f80;   // thin runs sliding down
  float bub = smoothstep(0.78, 0.9, vn(p*18.0 + 3.0));
  float bubs = smoothstep(0.8, 0.88, vn(p*60.0 + 9.0))*f80;
  float ripple = sin(dot(p, vec3(0.0, 120.0, 0.0)) + fbm(p*10.0)*8.0 + TIME*0.6)*0.5+0.5;
  vec2 wt = worley(p*30.0 + fbm(p*6.0)*1.5);
  float skin = (1.0 - smoothstep(0.0, 0.12, wt.y - wt.x))*f80;   // a dull wrinkled skin where it has setp
  float setp = smoothstep(0.45, 0.65, fbm(p*3.0 + 11.0));
  c *= 1.0 - skin*setp*0.5;
  pH = fbm(p*12.0)*0.4 + drip*0.5 + runs*0.4*b80 + bub*0.8*b30 + bubs*0.5*b80 + ripple*0.15*b80 + skin*0.4*setp*b80;
  pRough = mix(0.05, 0.3, fbm(p*5.0 + 3.0)) + bub*0.1 + setp*0.35 + skin*setp*0.2;
  c += vec3(0.05,0.07,0.02)*smoothstep(0.6,0.9,fbm(p*3.0+8.0));   // an oily green sheen in the pools
  c = mix(c, vec3(0.16,0.11,0.07), setp*0.4);
  pAlb = c;
 } else if (m < 3.5) {     // eye: the land's warning hue
  flatC = warn; pAlb = warn*0.6; pEm = warn*3.2; pRough = 0.2;
 } else if (m < 4.5) {     // rope
  flatC = vec3(0.50,0.42,0.31);
  float tw = sin((p.x+p.y+p.z)*140.0)*0.5+0.5;
  pAlb = vec3(0.50,0.42,0.31)*(0.75+0.35*tw*f80)*(0.85+0.3*fbm(p*9.0));
  pH = tw*f80; pRough = 0.95;
 } else if (m < 5.5) {     // wood
  flatC = vec3(0.42,0.30,0.19);
  float g = sin((p.x*1.7 + fbm(p*vec3(3.0,7.0,0.7))*1.4)*31.4)*0.5+0.5;
  vec3 c = mix(vec3(0.30,0.20,0.12), vec3(0.52,0.38,0.24), g);
  c *= 0.8 + 0.35*fbm(p*2.0);
  c = mix(c, vec3(0.62,0.58,0.5), smoothstep(0.62,0.8,fbm(p*4.0+1.0))*0.35);   // ash ground in
  pAlb = c; pH = g*0.6*f30; pRough = 0.85;
 } else if (m < 6.5) {     // iron
  flatC = vec3(0.24,0.23,0.22);
  float rust = smoothstep(0.45,0.75,fbm(p*6.0));
  pAlb = mix(vec3(0.22,0.21,0.2), vec3(0.45,0.22,0.1), rust);
  pMetal = 0.7*(1.0-rust); pRough = mix(0.45, 0.9, rust); pH = rust*fbm(p*40.0)*f30;
 } else if (m < 7.5) {     // claws and teeth
  flatC = vec3(0.86,0.82,0.74);
  pAlb = mix(vec3(0.9,0.86,0.76), vec3(0.35,0.3,0.24), smoothstep(0.3,1.0,fbm(p*20.0)));
  pRough = 0.35;
 } else if (m > 11.5) {    // fur: laid in locks that lie back along the body and down its flanks, dark on the back, pale beneath
  flatC = hide;
  // the way the hair lies: back along the body, and down, across the surface
  vec3 flow = normalize(vec3(0.0, -0.55, -1.0));
  vec3 t = flow - n*dot(flow, n); t = length(t) > 1e-3 ? normalize(t) : normalize(cross(n, vec3(1.0, 0.0, 0.0)));
  vec3 bt = cross(n, t);
  float u = dot(p, t), v = dot(p, bt);
  float lockn = vn(vec3(u*28.0, v*95.0, dot(p, n)*28.0) + fbm(p*9.0)*1.1);   // locks
  float strand = vn(vec3(u*70.0, v*600.0, 0.0) + fbm(p*20.0)*0.6);           // single hairs
  float strand2 = vn(vec3(u*120.0, v*1100.0, 3.0));
  float under = smoothstep(-0.35, 0.45, n.y);
  vec3 c = mix(fur_pale, hide, under);                      // pale beneath, its own colour on the flanks
  float back = smoothstep(0.55, 0.95, n.y) * (0.6 + 0.4*fbm(p*3.0));
  c = mix(c, fur_dark, back*0.55);                          // darker along the spine
  c = mix(c, fur_dark, smoothstep(0.55, 0.85, fbm(p*2.2 + 9.0))*0.25);   // and in broad patches
  // spots, each a ragged ring or a blot (fur_spots), fading toward the belly
  vec2 ws = worley(p*vec3(13.0, 16.0, 10.0) + fbm(p*8.0)*0.6);
  float spot = (1.0 - smoothstep(0.18, 0.34, ws.x)) * fur_spots * smoothstep(-0.2, 0.3, n.y) * f30;
  c = mix(c, fur_dark*0.7, spot);
  // rings on the tail (behind the body, low): fur_rings across its length
  float ring = smoothstep(0.55, 0.7, sin(r_p.z*fur_rings*6.2832)*0.5 + 0.5) * step(0.5, fur_rings) * step(r_p.z, fur_tail);
  c = mix(c, fur_dark*0.6, ring);
  float tipl = smoothstep(0.55, 0.9, strand);
  c *= 0.84 + 0.3*lockn*f80 + (1.0 - f80)*0.15;   // the locks' light and shade (an even tone, far off)
  c = mix(c, fur_pale, tipl*0.28*f200);                     // light hair tips
  c *= 1.0 - smoothstep(0.6, 0.95, 1.0 - strand2)*0.25*f200;  // dark between the hairs
  pAlb = c; pRough = 0.88 - tipl*0.1;
  pH = lockn*0.7*b30 + strand*0.35*b200 - (1.0 - lockn)*0.2*b30;
 } else if (m > 10.5) {    // skin: weathered, pale from the hood, grey with ash in its lines
  flatC = vec3(0.6,0.48,0.4);
  float nn = fbm(p*9.0);
  vec3 c = mix(vec3(0.5,0.38,0.32), vec3(0.68,0.56,0.47), nn);
  c = mix(c, vec3(0.62,0.4,0.36), smoothstep(0.55,0.8,fbm(p*5.0+2.0))*0.3);
  float pore = smoothstep(0.75, 0.9, vn(p*260.0))*f200;
  c *= 1.0 - pore*0.12;
  if (vary > 0.0) c *= mix(vec3(1.0), mix(vec3(1.14, 1.08, 1.02), vec3(0.6, 0.47, 0.39), own_h(8.0)), vary);   // fair to dark
  pAlb = c*flesh; pRough = 0.7 - nn*0.15; pH = pore*-0.2*b200 + nn*0.2*b30;
 } else if (m > 9.5) {     // leather: dark, oiled once and long since cracked, scuffed pale where it bends
  flatC = vec3(0.2,0.14,0.1);
  float nn = fbm(p*6.0);
  vec3 c = mix(vec3(0.11,0.075,0.05), vec3(0.27,0.18,0.11), nn);
  vec2 wl = worley(p*55.0 + fbm(p*8.0)*0.8);
  float crk = (1.0 - smoothstep(0.0, 0.05, wl.y - wl.x))*f80;
  float scuff = smoothstep(0.6, 0.85, fbm(p*12.0 + 4.0));
  c = mix(c, vec3(0.42,0.33,0.24), scuff*0.45);
  c *= 1.0 - crk*0.35;
  float stitch = step(0.5, fract(p.y*90.0))*smoothstep(0.9, 0.97, vn(p*vec3(3.0, 0.5, 3.0)))*f200;
  c = mix(c, vec3(0.5,0.44,0.34), stitch*0.6);
  if (vary > 0.0) c *= mix(vec3(1.0), mix(vec3(0.72, 0.72, 0.75), vec3(1.45, 1.25, 1.0), own_h(9.0)), vary);   // black to tan
  pAlb = c; pRough = mix(0.45, 0.85, scuff); pH = nn*0.3*b30 - crk*0.5*b80 + stitch*0.2*b200;
 } else if (m > 8.5) {     // cloth: coarse linen gone grey with ash, dyed (cloth), creased, stained, mended, worn to holes
  flatC = vec3(0.36,0.33,0.29)*own_cloth();
  float wx = sin(p.x*180.0 + p.y*14.0)*0.5+0.5, wy = sin(p.y*180.0 + p.z*14.0)*0.5+0.5;
  float weave = mix(wx, wy, step(0.5, fract((p.x+p.y+p.z)*90.0)))*f200;
  float nn = fbm(p*9.0);
  float br = vn(p*20.0 + fbm(p*4.0)*2.2);
  br = mix(br, floor(br*4.0)/4.0, 0.6);           // dabs of paint
  vec3 c = mix(vec3(0.3,0.28,0.25), vec3(0.68,0.63,0.56), nn) * (0.76 + 0.48*br);
  // hanging folds, long and soft, and the creases of wear across them
  float fold = 1.0 - abs(2.0*vn(vec3(p.x*16.0, p.y*2.4, p.z*16.0) + fbm(p*3.0)*0.9) - 1.0);
  float cr = 1.0 - abs(2.0*vn(vec3(p.x*7.0, p.y*34.0, p.z*7.0) + fbm(p*5.0)*1.6) - 1.0);
  float crease = smoothstep(0.82, 0.97, cr)*smoothstep(0.35, 0.65, fbm(p*4.0 + 13.0))*f30;
  c *= (0.62 + 0.55*fold) * (1.0 - crease*0.4);
  vec3 dye = own_cloth(), under = vec3(0.8,0.76,0.68);
  vec3 vo = vec3(own_h(5.0), own_h(6.0), own_h(7.0)) * 17.0 * step(0.001, vary);   // its own stains and patches
  if (vary > 0.0) {
   dye *= mix(1.0, mix(0.7, 1.22, own_h(1.0)), vary);   // darker or paler
   dye *= mix(vec3(1.0), mix(vec3(0.86, 0.94, 1.1), vec3(1.12, 0.98, 0.82), own_h(2.0)), vary);   // cooler or warmer
   float gy = dot(dye, vec3(0.3, 0.5, 0.2));
   dye = mix(vec3(gy), dye, mix(1.0, mix(0.6, 1.3, own_h(3.0)), vary));
   // the trousers: undyed, or brown, or a faded blue or green, worn by someone else first
   float tw = own_h(4.0);
   vec3 tr = tw < 0.3 ? vec3(0.8,0.76,0.68) : (tw < 0.55 ? vec3(0.55,0.44,0.34) : (tw < 0.8 ? vec3(0.5,0.56,0.66) : vec3(0.56,0.6,0.5)));
   under = mix(under, tr, vary);
  }
  c *= mix(under, dye, smoothstep(dye_from - 0.02, dye_from + 0.02, r_p.y));
  float fade = smoothstep(0.3, 0.95, top)*0.3;   // sun-faded on top, the dye kept in the folds
  c = mix(c, vec3(0.55,0.51,0.45), fade*(0.5 + 0.5*fold));
  float stain = smoothstep(0.5, 0.8, fbm(p*5.0 + 6.0 + vo));
  c = mix(c, vec3(0.1,0.08,0.07), stain*0.55);
  // mended: a patch of other cloth here and there, its seam stitched pale
  float pv = vn(p*vec3(3.6, 2.7, 3.6) + 21.0 + vo);
  float patch = smoothstep(0.8 - 0.06*vary*own_h(10.0), 0.81 - 0.06*vary*own_h(10.0), pv);   // (some mended more often)
  vec3 pc = vec3(0.42,0.38,0.31);
  if (vary > 0.0) pc = mix(pc, mix(vec3(0.5,0.3,0.24), vec3(0.3,0.34,0.42), own_h(11.0)) * mix(0.8, 1.2, own_h(12.0)), 0.6*vary);   // of some other cloth, faded
  c = mix(c, pc*(0.7 + 0.5*nn), patch*0.85);
  float seam = (1.0 - smoothstep(0.0, 0.012, abs(pv - 0.805)))*f80;
  float stitch = seam*step(0.5, fract((p.x + p.z + p.y)*70.0));
  c = mix(c*(1.0 - seam*0.5), vec3(0.7,0.64,0.52), stitch*0.7);
  float hole = smoothstep(0.83, 0.9, fbm(p*16.0 + 2.0))*f80;
  float fray = smoothstep(0.76, 0.83, fbm(p*16.0 + 2.0))*(1.0 - hole)*f80;
  c = mix(c, vec3(0.62,0.58,0.5), fray*0.5);
  c *= (0.82 + 0.3*weave) * (1.0 - hole*0.85);
  pAlb = c; pRough = 0.97; pH = weave*0.35*b200 - hole*0.8*b80 + br*0.2 + fold*0.9*b30 - crease*0.7*b30 - seam*0.3*b80 + patch*0.15;
 } else if (m < 8.5) {     // gold leaf, laid in squares over black lacquer, worn through where it was touched
  flatC = vec3(0.83,0.64,0.28);
  vec2 sq = abs(fract(p.xy*vec2(38.0, 38.0) + vec2(fbm(p*6.0))*0.3) - 0.5);
  float seam = smoothstep(0.44, 0.5, max(sq.x, sq.y))*f80;           // the edges of each leaf
  float worn = smoothstep(0.55, 0.72, fbm(p*7.0 + 3.0) + (vn(p*60.0) - 0.5)*0.25*f80);
  float tone = fbm(p*16.0);
  vec3 gold = mix(vec3(0.72,0.52,0.2), vec3(0.98,0.8,0.42), tone);
  gold *= 1.0 - seam*0.25;
  pAlb = mix(gold, vec3(0.06,0.05,0.045), worn);
  pMetal = 0.95*(1.0 - worn);
  pRough = mix(0.22 + tone*0.15 + seam*0.2, 0.6, worn);
  pH = -worn*0.6*b30 + seam*0.25*b80 + tone*0.15*b80;
 }
 if (m < 1.5 || (m > 5.5 && m < 8.5) || m > 8.5) {
  pAlb *= mix(0.68, 1.12, top);                        // light from above, dark below
  float dust = smoothstep((m > 11.5 ? 0.16 : (m > 8.5 ? 0.7 : 0.28)) * dust_k, 0.0, r_p.y) * (0.6 + 0.4*fbm(p*8.0));
  pAlb = mix(pAlb, vec3(0.56,0.51,0.45), dust*0.75);    // ash dust on feet and shins
  pRough = mix(pRough, 0.95, dust);
 }
 pAlb *= 1.0 - seam_e*0.45; pH += seam_e*0.35;
 if (m != 3.0 && (m < 8.5 || m > 8.5)) {
  pAlb *= mix(0.45, 1.0, occ);
  pAlb = mix(pAlb, vec3(0.5,0.46,0.4), (1.0-occ)*0.35*step(m, 1.5));   // ash caked in the hollows
  pRough = mix(pRough, 0.95, (1.0-occ)*0.5);
 }
}

void paint_fragment(inout vec3 albedo, inout float roughness, inout float metallic, inout vec3 emission, inout vec3 normal, vec3 vertex, bool front) {
	vec3 a; vec3 e; float r; float m; float h;
	paint(v_rest, v_rest_n, v_mat, v_occ, a, e, r, m, h);
	// (darker than the preview page's: Godot's sky light and filmic curve lift a pale albedo further)
	albedo = a * (v_oh0.w > 0.5 ? 1.0 : 0.7); roughness = r; metallic = m; emission = e;
	if (v_oh0.w > 0.5) {
		// an eye: wet and deep, hottest where it looks straight back, dim and dark-rimmed at its edge, and (a form's)
		// split by a black slit that turns to follow the one who looks at it
		vec3 nv = normalize(normal); vec3 vv = normalize(-vertex);
		float ndv = clamp(dot(nv, vv), 0.0, 1.0);
		vec3 q = nv - vv*ndv;
		float slit = (1.0 - smoothstep(0.07, 0.16, abs(q.x))) * smoothstep(0.35, 0.7, ndv) * pupil;
		float ring = (1.0 - smoothstep(0.16, 0.3, abs(q.x))) * smoothstep(0.35, 0.7, ndv) * pupil * (1.0 - slit);
		emission *= (0.25 + 1.5*pow(ndv, 2.5) + ring*1.2) * (1.0 - slit*0.96);
		albedo *= mix(0.25, 1.0, smoothstep(0.1, 0.5, ndv)) * (1.0 - slit*0.95);
		roughness = 0.08;
	}
	normal = my_bump(vertex, normal, vec2(dFdx(h), dFdy(h)) * 2.8, front ? 1.0 : -1.0);
}
