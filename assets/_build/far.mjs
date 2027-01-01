// Modellerin uzaktan görünen sade hâllerini dosyalarına ekler. Kullanım: node far.mjs <dokular> model.glb...   (far.py çağırır)
//
// Godot'nun kendi basamakları bu çizimlerde işe yaramaz: yüzeyler düz renkli, köşeler keskin olduğu için birleştiremez,
// model 25 metreye kadar bütün üçgenleriyle çizilir. Burada basamağı göz seçer: model her uzaklıkta beş yandan küçük bir
// resme çizilir, sadeleşmişi ile tam hâlinin resmi ayırt edilmiyorsa o uzaklıkta sadesi kullanılır. Parmaklık, zincir gibi
// inceler bu yüzden kaybolmaz. Modelin kendi verisi değişmez; basamaklar dosyanın sonuna, sıkıştırılmış olarak eklenir:
//   primitives[i].extras.far = { view, size, more, steps: [[ekran noktasının boyu (m), üçgen], ...] }
// `more` basamakların eklediği köşe sayısıdır: eski bir köşenin yeri ve dokusu, yeni bir ışık yönü. Numaraları modelinkilerden
// sonra gelir. Sıkıştırmayı `packed` yazar, içeri alırken far_steps.gd okuyup modele takar. Yeniden çalıştırınca eskileri silinir.
import fs from 'fs';
import os from 'os';
import path from 'path';
import zlib from 'zlib';

const HOME = process.env.MESHOPT ?? path.join(os.homedir(), '.cache/castlecrime/node_modules/meshoptimizer');
const { MeshoptSimplifier, MeshoptEncoder } = await import(path.join(HOME, 'index.js'));
await MeshoptSimplifier.ready;
await MeshoptEncoder.ready;

// Basamaklar
const LESS = 0.7, SAVED = 60; // bir öncekinin bu kadarından az üçgen tutmalı ve en az bu kadar üçgen eksiltmeli, yoksa değmez
const LEAST = 48;             // üçgen; bundan hafifi olduğu gibi kalır
const GRID = Math.SQRT2;      // uzaklıklar bu katla büyür
const FINEST = 0.0025;        // m, en yakın basamakta ekran noktasının boyu (1080p'de 1,8 metreden)
const COARSEST = 0.17;        // m
const BOLD = 3;               // her parça önce noktanın GRID ** BOLD katı kaymayla denenir, gözün takıldığı parça geri verilir
const TURNS = 40;             // en çok bu kadar kez bakılır
const BLAME = 0.3;            // farkta en suçlunun bu kadarı payı olan parça da geri verilir
const NOTHING = new Uint32Array(0);
// Hiç sadeleşmeyenler: aynanın camı (görüntüsü köşelerinin yönünden hesaplanır, visuals/mirrors) ve cilalı döşeme (tahtaların yönü
// 4 derece dönse lambanın yerdeki parlaması uzakta söner).
const WHOLE = ['mirror_glass', 'floor_wood_large', 'floor_wood_large_dark'];
// Göz: iki resmin SPOT x SPOT noktalık yerlerdeki farkı (0-1)
const SEE_SOFT = 0.10;        // yumuşatılmış renk farkı: uzaktan bakan göz bunu görür
const SEE_ROUGH = 0.17;       // noktaların tek tek farkı: biçim değişmesin
const SEE_ALL = 0.024;        // bütün modelin yumuşatılmış ortalama farkı
const ALONE = 0.85;           // parça tek başına bakılınca sınırların bu kadarı
const SPOT = 5, REACH = SPOT >> 1;
const VIEWS = [[20, 10], [100, -12], [165, 20], [235, 5], [310, 35]];   // derece: yandan, yukarıdan
const MOST = 260;             // nokta, modelin resimdeki en büyük boyu
const TINY = 5;               // nokta, bundan küçük görünen model daha çok sadeleşmez
const SUPER = 2;              // her nokta 2 x 2 örnekten
const BACKGROUND = 0.35;
// Sadeleştirme
const KEPT = 0.72;            // parça yüzeyinin en az bu kadarını korumalı, yoksa yassılıp kaybolmuştur
const DUST = 1.4;             // nokta; yalnız bundan küçük parça düşer
const SHADE = 0.1;            // şeridin içindeki ton (meshoptimizer: 1 / ağırlık kadar değişme, o kadar yol kaymaya denktir)
const PICTURE = 48.0;         // resim ne kadar kayarsa o kadar hata
const RAMPS = 0.375;          // treasure.png: üstü resim, altı 32 sütun renk ve 8 sıra cila (treasure_art.py)
const INSIDE = 0.3;           // sade yüzün köşesi ışığını modelin aslından, köşeden yüzün ortasına bu kadar içeriden alır
const SLACK = 3;              // aslında ters yöne bakan yüz bu kadar kayma kadar uzak sayılır
const SAME = Math.cos(15 * Math.PI / 180);    // eski köşenin yönü bu kadar yakınsa yeni köşe açılmaz

const WIDTH = { SCALAR: 1, VEC2: 2, VEC3: 3, VEC4: 4, MAT4: 16 };
const TYPES = { 5126: Float32Array, 5125: Uint32Array, 5123: Uint16Array, 5121: Uint8Array };

function load(file) {
	const raw = fs.readFileSync(file), size = raw.readUInt32LE(12), bin = raw.subarray(20 + size);
	return [JSON.parse(raw.subarray(20, 20 + size).toString()), Buffer.from(bin.subarray(8, 8 + bin.readUInt32LE(0)))];
}

function save(file, doc, blob) {
	let text = Buffer.from(JSON.stringify(doc));
	text = Buffer.concat([text, Buffer.alloc((4 - text.length % 4) % 4, ' ')]);
	const head = Buffer.alloc(20), middle = Buffer.alloc(8);
	head.write('glTF'); head.writeUInt32LE(2, 4); head.writeUInt32LE(28 + text.length + blob.length, 8); head.writeUInt32LE(text.length, 12); head.write('JSON', 16);
	middle.writeUInt32LE(blob.length); middle.write('BIN\0', 4);
	fs.writeFileSync(file, Buffer.concat([head, text, middle, blob]));
}

function view(doc, blob, index) {
	const acc = doc.accessors[index], from = doc.bufferViews[acc.bufferView], Type = TYPES[acc.componentType];
	const start = blob.byteOffset + (from.byteOffset ?? 0) + (acc.byteOffset ?? 0), count = acc.count * WIDTH[acc.type];
	return new Type(blob.buffer.slice(start, start + count * Type.BYTES_PER_ELEMENT));
}

// Eski basamaklar dosyanın sonundadır: ilkinin başladığı yerden kesilir (glb_tools.py, `load` da aynısını yapar).
function strip(doc, blob) {
	const old = doc.meshes.flatMap(mesh => mesh.primitives).filter(prim => prim.extras?.far);
	if (!old.length) return blob;
	const first = Math.min(...old.map(prim => prim.extras.far.view));
	blob = blob.subarray(0, doc.bufferViews[first].byteOffset);
	doc.bufferViews.length = first;
	for (const prim of old) {
		delete prim.extras.far;
		if (!Object.keys(prim.extras).length) delete prim.extras;
	}
	return blob;
}

// Ekran kartı son kullandığı köşeleri elinde tutar: üçgenler ona göre sıralanır, köşelerin numarası değişmez.
function ordered(index) {
	const sorted = Uint32Array.from(index), [place] = MeshoptEncoder.reorderMesh(sorted, true, false);
	const back = new Uint32Array(place.length);
	place.forEach((now, old) => { if (now != 0xffffffff) back[now] = old; });
	return sorted.map(i => back[i]);
}

const textures = {};
function texture(name) {   // far.py'nin yazdığı ham resim: en, boy, sonra RGB
	if (!textures[name]) {
		const raw = fs.readFileSync(path.join(process.argv[2], `${name}.raw`));
		textures[name] = { wide: raw.readUInt32LE(0), high: raw.readUInt32LE(4), data: new Uint8Array(raw.buffer, raw.byteOffset + 8, raw.length - 8) };
	}
	return textures[name];
}

const unit = v => { const size = Math.hypot(...v) || 1; return v.map(x => x / size); };
const dot3 = (a, b) => a[0] * b[0] + a[1] * b[1] + a[2] * b[2];

const less3 = (a, b) => [a[0] - b[0], a[1] - b[1], a[2] - b[2]];
const cross = (a, b) => [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]];
const facing = (a, b, c) => unit(cross(less3(b, a), less3(c, a)));

// Parçanın aslı: bir noktaya en yakın yerindeki ışık yönü sorulur.
class Faces {
	constructor(model, index) {
		this.list = [];
		for (let t = 0; t < index.length; t += 3) {
			const corners = Array.from(index.subarray(t, t + 3)), [a, b, c] = corners.map(i => model.points.get(i)), ab = less3(b, a), ac = less3(c, a);
			const middle = [0, 1, 2].map(k => (a[k] + b[k] + c[k]) / 3);
			this.list.push({ a, ab, ac, turns: corners.map(i => model.turns.get(i)), way: unit(cross(ab, ac)), middle, reach: Math.max(...[a, b, c].map(p => Math.hypot(...less3(p, middle)))) });
		}
	}

	turn(point, way, slack) {
		let nearest = Infinity, found;
		for (const face of this.list) {
			const turned = (1 - dot3(face.way, way)) * slack, far = less3(point, face.middle);
			if (Math.sqrt(dot3(far, far)) - face.reach + turned >= nearest) continue;
			const at = closest(less3(point, face.a), face.ab, face.ac), away = Math.sqrt(at[2]) + turned;
			if (away < nearest) { nearest = away; found = [face, at]; }
		}
		const [{ turns }, [v, w]] = found;
		return unit([0, 1, 2].map(k => turns[0][k] * (1 - v - w) + turns[1][k] * v + turns[2][k] * w));
	}
}

// Üçgenin `p` noktasına en yakın yeri (v, w) ve uzaklığın karesi; hepsi ilk köşeye göre (Ericson, Real-Time Collision Detection).
function closest(p, ab, ac) {
	const at = (v, w) => { const gap = [0, 1, 2].map(k => p[k] - ab[k] * v - ac[k] * w); return [v, w, dot3(gap, gap)]; };
	const d1 = dot3(ab, p), d2 = dot3(ac, p);
	if (d1 <= 0 && d2 <= 0) return at(0, 0);
	const bp = less3(p, ab), d3 = dot3(ab, bp), d4 = dot3(ac, bp);
	if (d3 >= 0 && d4 <= d3) return at(1, 0);
	const vc = d1 * d4 - d3 * d2;
	if (vc <= 0 && d1 >= 0 && d3 <= 0) return at(d1 / (d1 - d3), 0);
	const cp = less3(p, ac), d5 = dot3(ab, cp), d6 = dot3(ac, cp);
	if (d6 >= 0 && d5 <= d6) return at(0, 1);
	const vb = d5 * d2 - d1 * d6;
	if (vb <= 0 && d2 >= 0 && d6 <= 0) return at(0, d2 / (d2 - d6));
	const va = d3 * d6 - d5 * d4;
	if (va <= 0 && d4 >= d3 && d5 >= d6) { const w = (d4 - d3) / (d4 - d3 + d5 - d6); return at(1 - w, w); }
	const sum = va + vb + vc;
	return at(vb / sum, vc / sum);
}

// Sonuna eklenebilen sayı dizisi.
class Rows {
	constructor(width, data) { this.width = width; this.count = data.length / width; this.data = Float32Array.from(data); }
	get(i) { return this.data.subarray(i * this.width, (i + 1) * this.width); }
	add(row) {
		if ((this.count + 1) * this.width > this.data.length) { const more = new Float32Array(this.data.length * 2 + 64); more.set(this.data); this.data = more; }
		this.data.set(row, this.count * this.width);
		return this.count++;
	}
}

class Model {
	constructor(doc, blob, prim) {
		this.points = new Rows(3, view(doc, blob, prim.attributes.POSITION));
		this.turns = new Rows(3, view(doc, blob, prim.attributes.NORMAL));
		this.at = new Rows(2, view(doc, blob, prim.attributes.TEXCOORD_0));
		this.index = Uint32Array.from(view(doc, blob, prim.indices));
		this.own = this.points.count;
		this.from = {};   // yeni köşenin yerini ve dokusunu aldığı eski köşe
		const color = doc.materials[prim.material].pbrMetallicRoughness.baseColorTexture;
		const art = color ? doc.images[doc.textures[color.index].source].name : 'palette';
		this.texture = texture(art);
		this.ramps = art == 'treasure';
		this.cells = art == 'dungeon_texture';   // 8 x 4 hücre, her biri aşağıdan yukarı açılan tek renk; ahşapla taşın sağ kenarında açık bir şerit
		this.seen = VIEWS.map(([yaw, pitch]) => eye(yaw * Math.PI / 180, pitch * Math.PI / 180));
		for (const eye of this.seen) for (let i = 0; i < this.own; i++) this.place(eye, i);
		this.weld();
		this.split();
		this.made = new Map();
	}

	// Gözün baktığı yönden köşenin ekrandaki yeri (m), derinliği ve aydınlığı.
	place(eye, i) {
		const p = this.points.get(i), n = this.turns.get(i), x = dot3(p, eye.right), y = dot3(p, eye.up);
		eye.spots.add([x, y, dot3(p, eye.to)]);
		eye.light.add([0.4 + 0.25 * (n[1] * 0.5 + 0.5) + 0.5 * Math.max(0, dot3(n, eye.lamp)), 0.25 * Math.max(0, dot3(n, eye.half)) ** 24]);
	}

	// Aynı yerde aynı rengi taşıyan köşeler, yönleri ayrı da olsa, tek bir düğümdür: sadeleşen onlardır.
	weld() {
		const same = MeshoptSimplifier.generatePositionRemap(this.points.data, 3), nodes = new Map(), many = new Map();
		this.node = new Uint32Array(this.own);
		this.corners = [];
		const place = [], marks = [];
		for (let i = 0; i < this.own; i++) {
			const [u, v] = this.at.get(i), ramp = this.cells || this.ramps && v > RAMPS, rows = this.cells ? 4 : 8;
			const zone = ramp ? Math.floor(u * 32) + 100 * Math.floor(v * rows) : `${Math.round(u * 2048)},${Math.round(v * 2048)}`;
			const key = `${same[i]}|${zone}`;
			if (!nodes.has(key)) {
				nodes.set(key, this.corners.length);
				this.corners.push([]);
				place.push(...this.points.get(i));
				marks.push(ramp ? v * rows % 1 : 0, ramp ? 0 : u * PICTURE, ramp ? 0 : v * PICTURE);
				many.set(same[i], (many.get(same[i]) ?? 0) + 1);
			}
			this.node[i] = nodes.get(key);
			this.corners[this.node[i]].push(i);
		}
		this.places = Float32Array.from(place);
		this.marks = Float32Array.from(marks);
		this.locks = Uint8Array.from(this.corners, list => many.get(same[list[0]]) > 1 ? 2 : 0);   // iki rengin sınırı sınır kalır
		this.spot = MeshoptSimplifier.generatePositionRemap(this.places, 3);
	}

	// Birbirine değmeyen parçalar: tahta, çivi, halka... Her biri kendi başına sadeleşir.
	split() {
		const parent = Uint32Array.from(this.spot.keys()), islands = new Map();
		const find = a => { while (parent[a] != a) a = parent[a] = parent[parent[a]]; return a; };
		const index = Uint32Array.from(this.index, i => this.node[i]);
		for (let t = 0; t < index.length; t += 3) for (const k of [1, 2]) parent[find(this.spot[index[t + k]])] = find(this.spot[index[t]]);
		for (let t = 0; t < index.length; t += 3) {
			const key = find(this.spot[index[t]]);
			if (!islands.has(key)) islands.set(key, []);
			islands.get(key).push(t);
		}
		this.islands = [...islands.values()].map(list => {
			const low = [1e9, 1e9, 1e9], high = [-1e9, -1e9, -1e9], nodes = Uint32Array.from(list.flatMap(t => [index[t], index[t + 1], index[t + 2]]));
			for (const i of nodes) for (let k = 0; k < 3; k++) {
				low[k] = Math.min(low[k], this.places[i * 3 + k]);
				high[k] = Math.max(high[k], this.places[i * 3 + k]);
			}
			const whole = Uint32Array.from(list.flatMap(t => [...this.index.subarray(t, t + 3)]));
			return { nodes, whole, area: this.area(nodes), tries: new Map(), boxes: this.seen.map(({ spots }) => bounds(spots, whole)),
				long: Math.hypot(high[0] - low[0], high[1] - low[1], high[2] - low[2]) };
		});
		this.boxes = this.seen.map(({ spots }) => bounds(spots, this.index));
		this.whole = this.islands.map(island => island.whole);
	}

	area(list) {
		let sum = 0;
		for (let t = 0; t < list.length; t += 3) {
			const [a, b, c] = [list[t] * 3, list[t + 1] * 3, list[t + 2] * 3], P = this.places;
			const ux = P[b] - P[a], uy = P[b + 1] - P[a + 1], uz = P[b + 2] - P[a + 2], vx = P[c] - P[a], vy = P[c + 1] - P[a + 1], vz = P[c + 2] - P[a + 2];
			sum += Math.hypot(uy * vz - uz * vy, uz * vx - ux * vz, ux * vy - uy * vx) / 2;
		}
		return sum;
	}

	// Ekran noktası `dot` metre iken beş yandan resimler. `parts`: her parçanın üçgen köşeleri.
	draw(parts, dot, boxes = this.boxes) {
		const scale = SUPER / dot, { wide: tw, high: th, data } = this.texture, at2 = this.at.data;
		return this.seen.map(({ spots: { data: place }, light: { data: light } }, n) => {
			const [low, high] = boxes[n];
			const w = (Math.ceil((high[0] - low[0]) / dot) + 2) * SUPER, h = (Math.ceil((high[1] - low[1]) / dot) + 2) * SUPER;
			const depth = new Float32Array(w * h).fill(-1e9), color = new Float32Array(w * h * 3).fill(BACKGROUND), who = new Int16Array(w * h).fill(-1);
			for (let part = 0; part < parts.length; part++) for (let index = parts[part], t = 0; t < index.length; t += 3) {
				const a = index[t], b = index[t + 1], c = index[t + 2];
				const ax = (place[a * 3] - low[0]) * scale + SUPER, ay = (place[a * 3 + 1] - low[1]) * scale + SUPER;
				const bx = (place[b * 3] - low[0]) * scale + SUPER, by = (place[b * 3 + 1] - low[1]) * scale + SUPER;
				const cx = (place[c * 3] - low[0]) * scale + SUPER, cy = (place[c * 3 + 1] - low[1]) * scale + SUPER;
				const area = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax);
				if (area <= 1e-9) continue;   // arkası dönük
				const x0 = Math.max(0, Math.ceil(Math.min(ax, bx, cx) - 0.5)), x1 = Math.min(w - 1, Math.floor(Math.max(ax, bx, cx) - 0.5));
				const y0 = Math.max(0, Math.ceil(Math.min(ay, by, cy) - 0.5)), y1 = Math.min(h - 1, Math.floor(Math.max(ay, by, cy) - 0.5));
				const az = place[a * 3 + 2], bz = place[b * 3 + 2], cz = place[c * 3 + 2];
				for (let y = y0; y <= y1; y++) for (let x = x0; x <= x1; x++) {
					const px = x + 0.5, py = y + 0.5;
					const ka = ((cx - bx) * (py - by) - (cy - by) * (px - bx)) / area, kb = ((ax - cx) * (py - cy) - (ay - cy) * (px - cx)) / area, kc = 1 - ka - kb;
					if (ka < 0 || kb < 0 || kc < 0) continue;
					const z = ka * az + kb * bz + kc * cz, at = y * w + x;
					if (z <= depth[at]) continue;
					depth[at] = z;
					who[at] = part;
					const u = ka * at2[a * 2] + kb * at2[b * 2] + kc * at2[c * 2], v = ka * at2[a * 2 + 1] + kb * at2[b * 2 + 1] + kc * at2[c * 2 + 1];
					const from = (Math.min(th - 1, Math.max(0, Math.floor(v * th))) * tw + Math.min(tw - 1, Math.max(0, Math.floor(u * tw)))) * 3;
					const lit = (ka * light[a * 2] + kb * light[b * 2] + kc * light[c * 2]) / 255, shine = ka * light[a * 2 + 1] + kb * light[b * 2 + 1] + kc * light[c * 2 + 1];
					color[at * 3] = data[from] * lit + shine; color[at * 3 + 1] = data[from + 1] * lit + shine; color[at * 3 + 2] = data[from + 2] * lit + shine;
				}
			}
			return shrunk(color, who, w, h);
		});
	}

	// Parçanın `FINEST * GRID ** level` metre kaymayla sadesi. Yassılıp kaybolursa daha az sadesi.
	less(island, level) {
		if (level < 0) return island.whole;
		if (!island.tries.has(level)) {
			const [nodes] = MeshoptSimplifier.simplifyWithAttributes(island.nodes, this.places, 3, this.marks, 3, [SHADE, 1, 1], this.locks, 0, FINEST * GRID ** level, ['ErrorAbsolute', 'Permissive', 'Sparse']);
			if (nodes.length == island.nodes.length) island.tries.set(level, island.whole);
			else island.tries.set(level, this.area(nodes) >= island.area * KEPT ? this.dress(island, nodes, FINEST * GRID ** level) : this.less(island, level - 1));
		}
		return island.tries.get(level);
	}

	// Sade yüzlerin köşelerine ışık yönü: modelin aslında oraya en yakın yerin yönü. Eski köşelerden biri o yöne bakıyorsa o
	// kullanılır, yoksa yenisi açılır.
	dress(island, nodes, error) {
		island.faces ??= new Faces(this, island.whole);
		const P = this.places, out = new Uint32Array(nodes.length);
		for (let t = 0; t < nodes.length; t += 3) {
			const spots = [0, 1, 2].map(k => P.subarray(nodes[t + k] * 3, nodes[t + k] * 3 + 3)), way = facing(...spots);
			const middle = [0, 1, 2].map(k => (spots[0][k] + spots[1][k] + spots[2][k]) / 3);
			for (let k = 0; k < 3; k++) {
				const node = nodes[t + k], turn = island.faces.turn(spots[k].map((x, n) => x + (middle[n] - x) * INSIDE), way, error * SLACK);
				let best = -1, most = -2;
				for (const i of this.corners[node]) {
					const now = dot3(turn, this.turns.get(i));
					if (now > most) { most = now; best = i; }
				}
				const key = `${node}|${turn.map(x => Math.round(x * 12))}`;
				if (most < SAME && !this.made.has(key)) {
					this.made.set(key, this.points.add(this.points.get(best)));
					this.from[this.made.get(key)] = best;
					this.turns.add(turn);
					this.at.add(this.at.get(best));
					for (const eye of this.seen) this.place(eye, this.made.get(key));
				}
				out[t + k] = most < SAME ? this.made.get(key) : best;
			}
		}
		return out;
	}

	// Parçanın tek başına bakılınca `dot` boylu noktada gözden kaçan hâlleri, en sadesinden aslına.
	hidden(island, power) {
		const dot = FINEST * GRID ** power;
		if (island.long < dot * DUST) return [NOTHING];
		const edge = dot * SPOT, boxes = island.boxes.map(([low, high]) => [low.map(x => x - edge), high.map(x => x + edge)]), out = [];
		let whole, last;
		for (let level = power + BOLD; level >= 0; level--) {
			const less = this.less(island, level);
			if (less == island.whole) break;
			if (less == last) continue;
			whole ??= this.draw([island.whole], dot, boxes);
			if (apart(whole, this.draw([less], dot, boxes), 1).most <= ALONE) out.push(less);
			last = less;
		}
		return [...out, island.whole];
	}

	// Noktanın boyu `dot` iken gözden kaçan en sade hâl; `most` köşeden azına inemiyorsa boş. Parçalar bir araya gelince resim
	// ayırt ediliyorsa (biri öbürünün içine battıysa) farkın olduğu yerdekiler biraz geri verilir, yeniden bakılır.
	plain(power, most) {
		const dot = FINEST * GRID ** power, looks = this.islands.map(island => this.hidden(island, power)), at = looks.map(() => 0), blamed = looks.map(() => 0);
		let whole;
		for (let turn = 0; turn < TURNS; turn++) {
			const parts = looks.map((list, n) => list[at[n]]);
			if (parts.reduce((sum, part) => sum + part.length, 0) > most) return null;
			whole ??= this.draw(this.whole, dot);
			const { most: seen, blame } = apart(whole, this.draw(parts, dot), parts.length);
			if (seen <= 1) return parts;
			const open = Array.from(blame, (share, n) => at[n] == looks[n].length - 1 ? 0 : share), worst = Math.max(...open);
			if (!worst) return null;
			open.forEach((share, n) => { if (share > worst * BLAME) at[n] = Math.min(looks[n].length - 1, at[n] + ++blamed[n]); });
		}
		return null;
	}

	steps() {
		if (this.index.length < LEAST * 3) return [];
		const size = Math.max(...this.boxes.map(([low, high]) => Math.max(high[0] - low[0], high[1] - low[1]))), out = [];
		let last = this.index.length;
		for (let power = 0; FINEST * GRID ** power <= Math.min(COARSEST, size / TINY) && last >= LEAST * 3 / 2; power++) {
			const dot = FINEST * GRID ** power;
			if (size / dot > MOST) continue;
			const parts = this.plain(power, Math.min(last * LESS, last - SAVED * 3));
			if (!parts) continue;
			const index = parts.flatMap(part => [...part]);
			if (!index.length) break;
			out.push([dot, ordered(index)]);
			last = index.length;
		}
		return out;
	}
}

function eye(yaw, pitch) {
	const to = [Math.sin(yaw) * Math.cos(pitch), Math.sin(pitch), Math.cos(yaw) * Math.cos(pitch)], right = [Math.cos(yaw), 0, -Math.sin(yaw)];
	const up = [to[1] * right[2] - to[2] * right[1], to[2] * right[0] - to[0] * right[2], to[0] * right[1] - to[1] * right[0]];
	const lamp = unit([0, 1, 2].map(k => to[k] * 0.6 + right[k] * 0.5 + up[k] * 0.62)), half = unit([0, 1, 2].map(k => lamp[k] + to[k]));
	return { to, right, up, lamp, half, spots: new Rows(3, []), light: new Rows(2, []) };
}

function bounds(spots, index) {
	const low = [1e9, 1e9], high = [-1e9, -1e9];
	for (const i of index) for (const k of [0, 1]) {
		const x = spots.data[i * 3 + k];
		low[k] = Math.min(low[k], x);
		high[k] = Math.max(high[k], x);
	}
	return [low, high];
}

function shrunk(color, who, w, h) {
	const W = w / SUPER, H = h / SUPER, out = new Float32Array(W * H * 3), full = new Uint8Array(W * H);
	for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
		const at = (y / SUPER | 0) * W + (x / SUPER | 0), from = y * w + x;
		if (who[from] >= 0) full[at] = 1;
		for (let k = 0; k < 3; k++) out[at * 3 + k] += color[from * 3 + k] / (SUPER * SUPER);
	}
	return { color: out, full, who, w: W, h: H };
}

// İki resmin farkı, sınırlara oranla (1'den büyükse göz görür), ve farkta her parçanın payı.
function apart(whole, less, count) {
	const maps = whole.map((a, n) => compare(a, less[n])), most = Math.max(...maps.map(map => map.most)), blame = new Float64Array(count);
	if (most > 1) whole.forEach((a, n) => {
		const b = less[n], { w, h } = a, { diff, here } = maps[n], limit = maps[n].mean > 1 ? 0 : 1, W = w * SUPER, bad = new Uint8Array(w * h);
		for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) if (here[y * w + x] > limit) {
			for (let v = Math.max(0, y - REACH); v <= Math.min(h - 1, y + REACH); v++) bad.fill(1, v * w + Math.max(0, x - REACH), v * w + Math.min(w, x + REACH + 1));
		}
		for (let y = 0; y < h * SUPER; y++) for (let x = 0; x < W; x++) {
			const at = (y / SUPER | 0) * w + (x / SUPER | 0), from = y * W + x;
			if (!bad[at]) continue;
			if (a.who[from] >= 0) blame[a.who[from]] += diff[at];
			if (b.who[from] >= 0 && b.who[from] != a.who[from]) blame[b.who[from]] += diff[at];
		}
	});
	return { most, blame };
}

function compare(a, b) {
	const { w, h } = a, diff = new Float32Array(w * h), here = new Float32Array(w * h), row = new Float64Array(4), W = w + 1;
	const sums = [0, 1, 2, 3].map(() => new Float64Array(W * (h + 1)));   // üç renk ve mutlak fark, soldan alttan toplanmış
	for (let y = 0; y < h; y++) {
		row.fill(0);
		for (let x = 0; x < w; x++) {
			const at = y * w + x;
			for (let k = 0; k < 3; k++) {
				const gap = a.color[at * 3 + k] - b.color[at * 3 + k];
				row[k] += gap;
				diff[at] = Math.max(diff[at], Math.abs(gap));
			}
			row[3] += diff[at];
			for (let k = 0; k < 4; k++) sums[k][(y + 1) * W + x + 1] = sums[k][y * W + x + 1] + row[k];
		}
	}
	let most = 0, mean = 0, full = 0;
	for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) {
		const at = y * w + x, x0 = Math.max(0, x - REACH), x1 = Math.min(w, x + REACH + 1), y0 = Math.max(0, y - REACH) * W, y1 = Math.min(h, y + REACH + 1) * W;
		const box = sum => Math.abs(sum[y1 + x1] - sum[y0 + x1] - sum[y1 + x0] + sum[y0 + x0]) / (SPOT * SPOT), soft = Math.max(box(sums[0]), box(sums[1]), box(sums[2]));
		here[at] = Math.max(soft / SEE_SOFT, box(sums[3]) / SEE_ROUGH);
		most = Math.max(most, here[at]);
		if (a.full[at] | b.full[at]) { mean += soft; full++; }
	}
	mean /= full * SEE_ALL;
	return { diff, here, mean, most: Math.max(most, mean) };
}

// Basamakların sıkıştırılmışı. Önce iki baytlık sayılar: yeni köşelerin aslı (bir öncekine göre), sonra her üçgenin en küçük
// numaralı köşesi (bir önceki üçgeninkine göre) ve öbür ikisinin ondan farkı. Küçük sayılar iyi sıkışsın diye önce hepsinin
// alt baytları, sonra üst baytları yazılır. En sonda yeni köşelerin yönleri: bütün x'ler, y'ler, z'ler, -127..127.
function packed(model, steps) {
	const extra = [...new Set(steps.flatMap(([, index]) => Array.from(index).filter(i => i >= model.own)))].sort((a, b) => model.from[a] - model.from[b] || a - b);
	const place = new Map(extra.map((i, k) => [i, model.own + k])), numbers = [], turns = [0, 1, 2].flatMap(k => extra.map(i => Math.round(model.turns.get(i)[k] * 127) & 255));
	if (model.own + extra.length > 65535) throw new Error('köşe çok');
	let last = 0;
	for (const i of extra) { numbers.push(model.from[i] - last); last = model.from[i]; }
	for (const [, index] of steps) {
		last = 0;
		for (let t = 0; t < index.length; t += 3) {
			let [a, b, c] = Array.from(index.subarray(t, t + 3), i => place.get(i) ?? i);
			while (a > b || a > c) [a, b, c] = [b, c, a];
			const step = a - last;
			numbers.push((step << 1 ^ step >> 31) & 0xffff, b - a, c - a);
			last = a;
		}
	}
	return [Buffer.from([...numbers.map(x => x & 255), ...numbers.map(x => x >> 8), ...turns]), extra.length];
}

const files = process.argv.slice(3);
let before = 0, after = 0;
for (const file of files) {
	let [doc, blob] = load(file);
	blob = strip(doc, blob);
	before += blob.length;
	for (const mesh of doc.meshes) for (const prim of mesh.primitives) {
		if (prim.indices === undefined || ['NORMAL', 'TEXCOORD_0'].some(kind => !(kind in prim.attributes)) || 'JOINTS_0' in prim.attributes || WHOLE.includes(mesh.name) || WHOLE.includes(path.basename(file, '.glb'))) continue;
		const started = Date.now(), model = new Model(doc, blob, prim), steps = model.steps();
		if (steps.length) {
			const [raw, more] = packed(model, steps), data = zlib.deflateSync(raw, { level: 9 });
			blob = Buffer.concat([blob, Buffer.alloc((4 - blob.length % 4) % 4), data]);
			doc.bufferViews.push({ buffer: 0, byteOffset: blob.length - data.length, byteLength: data.length });
			prim.extras = { ...prim.extras, far: { view: doc.bufferViews.length - 1, size: raw.length, more, steps: steps.map(([dot, index]) => [Math.round(dot * 1e5) / 1e5, index.length / 3]) } };
		}
		if (process.env.SAY) console.log(path.basename(file), mesh.name, model.index.length / 3, steps.map(([dot, index]) => `${index.length / 3}@${(dot * 1000).toFixed(0)}`).join('  '), `köşe ${model.own} + ${prim.extras?.far?.more ?? 0}, ${Date.now() - started} ms`);
	}
	blob = Buffer.concat([blob, Buffer.alloc((4 - blob.length % 4) % 4)]);
	after += blob.length;
	doc.buffers = [{ byteLength: blob.length }];
	save(file, doc, blob);
}
if (files.length) console.log(`${files.length} model, ${(before / 1e6).toFixed(1)} -> ${(after / 1e6).toFixed(1)} MB`);

export { Model, load, strip, apart, FINEST, GRID };
