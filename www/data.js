// Barbaros: devletler, limanlar, mallar, gemiler, tarih
export const NAT={
 pl:{n:'Barbaros',c:'#1f7a55',coat:[0x2f6a4a,0x7b2a1e,0x2f4a63],hat:'turban',port:'maghreb',yell:['Bismillah, yürüyün!','Alarga! Rampaya!','Yâ Allah, hücum!','Aman vermen!'],order:['Vira bismillah!','Çekin kürekleri!','Orsa! Orsa!','Topçular, ateş!']},
 os:{n:'Osmanlı',c:'#b01813',coat:[0x9c1f1a,0x1f4f7a,0x2c6a3c],hat:'bork',port:'ottoman',yell:['Allah Allah!','Ya Gazi!','Vurun yiğitler!'],hail:'Selâmün aleyküm kapudan, rûzgârın mübârek ola!'},
 es:{n:'İspanya',c:'#d9a520',coat:[0xc79a1e,0x8c1c1c,0x3b3b3b],hat:'morion',port:'iberia',yell:['¡Santiago y cierra, España!','¡A ellos!','¡Al abordaje!'],hail:'¡Alto! ¿Quién vive?'},
 ve:{n:'Venedik',c:'#8a1f3a',coat:[0x8a1f3a,0xb8862d,0x2a3f6a],hat:'barbuta',port:'venice',yell:['San Marco! San Marco!','Viva San Marco!','Dài, fioi!'],hail:'Bon dì, capitanio! Da dove vegnìu?'},
 ge:{n:'Ceneviz',c:'#e8e4da',coat:[0xd8d2c4,0xa52020,0x4a4a58],hat:'barbuta',port:'italy',yell:['San Zòrzo!','Pe Zêna!'],hail:'Bongiorno, patron! Cöse portæ?'},
 fr:{n:'Fransa',c:'#2b4fa8',coat:[0x2b4fa8,0xe0d9c4,0x6a2a2a],hat:'beret',port:'italy',yell:['Montjoie! Saint Denis!','À l’abordage!'],hail:'Holà du navire! Qui estes-vous?'},
 en:{n:'İngiltere',c:'#f0f0ea',coat:[0xb02424,0xe8e4d8,0x2f5a34],hat:'beret',port:'italy',yell:['Saint George for England!','Have at them!'],hail:'Ahoy! What ship be that?'},
 pt:{n:'Portekiz',c:'#2c7a4a',coat:[0x2c6a44,0xb8352a,0xd8d0bc],hat:'morion',port:'iberia',yell:['São Jorge!','Por Portugal!'],hail:'Ó da nau! Donde vindes?'},
 me:{n:'Memlükler',c:'#d8c23a',coat:[0xc9a227,0x6a4a86,0xe2d8bc],hat:'spike',port:'mamluk',yell:['Allahu ekber!','Yâ Mansûr!'],hail:'Es-selâmu aleyküm yâ reis!'},
 ka:{n:'Kuzey Afrika Beyleri',c:'#3a8f7a',coat:[0xd8cfb8,0x2f7a6a,0x8a5a30],hat:'turban',port:'maghreb',yell:['Yallah! Yallah!','Allahu ekber!'],hail:'Merhaba yâ reis, ehlen!'},
 sv:{n:'Rodos Şövalyeleri',c:'#c01818',coat:[0xb01616,0x222226,0xb01616],hat:'barbuta',port:'iberia',yell:['Pour la Foi!','Saint Jean!'],hail:'Halte! Au nom de la Religion!'},
 pr:{n:'Korsanlar',c:'#333333',coat:[0x4a3a2a,0x5a2a2a,0x3a4a4a],hat:'turban',port:'maghreb',yell:['Yağma!','Kaçırman!'],hail:'...'}
};
// kaptan sözleri: [yazı, ses kaydı]
export const SOZ={pl:['Vira bismillah! Yelken fora!','Çekin kürekleri, yiğitlerim!','Orsa! Orsa alabanda!','Topçular! Ateş!','Bismillah! Rampaya, yürüyün!','Yâ Allah! Hücum!','Aman vermen! Vurun!','Geri durun! Kalkanları kaldırın!','Tüfekçiler, nişan alın! Ateş!','Gemi bizimdir! Elhamdülillah!','Dayanın yiğitler! Gemi su alıyor!','Kara göründü!','Teslim olun! Canınız bağışlanacaktır!','Selâmün aleyküm! Yolunuz açık ola!'],
os:['Selâmün aleyküm kapudan! Rüzgârın mübârek ola!','Allah Allah! Yürüyün yiğitler!','Vurun bre! Ya gazi!','Devlet-i Aliyye’nin sancağına mı karşı gelirsin?','Aman reis! Teslimiz, vurma!'],
es:['¡Alto! ¿Quién vive?','¡Santiago y cierra, España!','¡A ellos! ¡Al abordaje!','¡Rendíos, corsarios, o al fondo iréis!','¡Cuartel! ¡Pedimos cuartel!'],
ve:['Bon dì, capitanio! Da dove vegnìu?','San Marco! San Marco!','Dài, fioi! A l’arrembaggio!','Basta! Arrendève, in nome de la Serenissima!','Pietà! Se arendemo!'],
ge:['Bongiorno, patron! Cose portæ?','San Zorzo! Pe Zena!','Avanti! A l’arrembaggio!','Zù e veie, ò ve mandemmo a fondo!','Pietæ! Se rendemmo!'],
fr:['Holà du navire! Qui êtes-vous?','Montjoie! Saint Denis!','À l’abordage!','Amenez les voiles, ou je vous coule!','Quartier! Nous nous rendons!'],
en:['Ahoy! What ship be that?','Saint George for England!','Have at them, lads!','Strike your sails, or be sunk!','Quarter! We yield, we yield!'],
pt:['Ó da nau! Donde vindes?','São Jorge! São Jorge!','Por Portugal! À abordagem!','Amainai as velas, ou ides ao fundo!','Misericórdia! Rendemo-nos!'],
me:['Es-selâmu aleyküm yâ reyyis!','Allahu ekber! Allahu ekber!','Yâ Mansûr! Uhcumû!','Tevakkafû! Hâzâ bahru’s-sultân!','El-emân! El-emân! İsteslemnâ!'],
ka:['Merhaba yâ reyyis, ehlen ve sehlen!','Yallah! Yallah yâ rical!','Allahu ekber! Aleyhim!','Vakkıf el-merkeb! Vakkıf!','El-emân yâ reyyis! Sellemnâ!'],
sv:['Halte! Au nom de la Religion!','Pour la Foi!','Saint Jean! Saint Jean!','Corsaire! Tu ne passeras pas!','Grâce! Nous rendons les armes!'],
pr:['Dur bakalım reis!','Yağma! Yağma!','Kaçırman! Rampa edin!','Yükünü bırak, canını kurtar!','Aman reis, vurma! Teslim!']};
for(const k in SOZ)if(k!=='pl'){NAT[k].hail=SOZ[k][0]}
export const NK=Object.keys(NAT);
// başlangıç ilişkileri: 1 müttefik, 0 tarafsız, -1 savaş
export const WARS=[['os','ve',0],['os','sv',-1],['es','ka',-1],['sv','me',-1],['sv','ka',-1],['os','me',0],['es','fr',-1],['pt','me',-1],['pt','ka',-1],['fr','ge',0],['en','fr',0],['en','es',1],['es','sv',1],['ve','sv',0],['es','ve',0]];
export const REL0={os:5,es:-45,ve:0,ge:-10,fr:0,en:0,pt:-25,me:15,ka:35,sv:-65,pr:-100};
export const GOODS={bugday:['Buğday',12],tuz:['Tuz',9],yag:['Zeytinyağı',26],sarap:['Şarap',24],kumas:['Kumaş',42],ipek:['İpek',110],baharat:['Baharat',95],kereste:['Kereste',18],demir:['Demir',34],mercan:['Mercan',78],hurma:['Hurma',16],bakir:['Bakır',38]};
export const GK=Object.keys(GOODS);
// id,ad,boylam,enlem,devlet,üslup,büyüklük,ucuz mallar,pahalı mallar
export const PORTS=[
['cez','Cezayir',3.06,36.80,'ka','maghreb',2,'bugday hurma mercan','kumas demir kereste'],
['bec','Becâye',5.08,36.76,'ka','maghreb',1,'bugday yag','demir ipek'],
['ora','Vahran',-.65,35.72,'ka','maghreb',1,'hurma tuz','kumas bakir'],
['cer','Cerbe',11.05,33.98,'ka','maghreb',1,'hurma yag','kereste bugday'],
['tun','Tunus',10.12,36.84,'ka','maghreb',2,'yag mercan hurma','baharat demir'],
['tra','Trablusgarp',13.18,32.92,'ka','maghreb',1,'tuz hurma','bugday kumas'],
['isk','İskenderiye',29.88,31.22,'me','mamluk',3,'baharat bugday ipek','kereste demir bakir'],
['bey','Beyrut',35.48,33.90,'me','mamluk',2,'ipek baharat','demir kumas'],
['ist','İstanbul',28.35,41.02,'os','ottoman',3,'kumas bakir','baharat ipek bugday'],
['gel','Gelibolu',26.72,40.38,'os','ottoman',1,'kereste bugday','sarap demir'],
['izm','İzmir',27.50,38.48,'os','ottoman',2,'yag kumas hurma','bakir demir'],
['mid','Midilli',26.32,38.81,'os','ottoman',1,'yag sarap','bugday kumas'],
['rod','Rodos',28.54,36.13,'sv','iberia',2,'sarap','bugday kereste ipek'],
['kan','Kandiye',25.13,35.36,'ve','venice',2,'sarap yag','bugday kereste'],
['mag','Magosa',33.95,35.12,'ve','venice',2,'tuz sarap','demir kereste'],
['kor','Korfu',19.32,39.62,'ve','venice',1,'yag tuz','bugday bakir'],
['pre','Preveze',20.74,38.95,'os','ottoman',1,'kereste yag','kumas demir'],
['ven','Venedik',12.42,45.40,'ve','venice',3,'kumas demir','ipek baharat bugday'],
['mal','Malta',14.50,36.10,'es','iberia',1,'tuz','bugday kereste sarap'],
['pal','Palermo',13.37,38.13,'es','italy',2,'bugday sarap','baharat kumas'],
['mes','Mesina',15.58,38.20,'es','italy',2,'ipek sarap','bugday demir'],
['cag','Kalyari',9.12,39.20,'es','italy',1,'tuz mercan','kumas yag'],
['bas','Bastia',9.60,42.35,'ge','italy',1,'kereste sarap','bugday tuz'],
['nap','Napoli',14.25,40.82,'es','italy',3,'kumas sarap','baharat ipek'],
['cen','Ceneviz',8.92,44.39,'ge','italy',3,'kumas demir','ipek baharat mercan'],
['mar','Marsilya',5.35,43.28,'fr','italy',2,'sarap kumas','baharat yag mercan'],
['tul','Tulon',5.95,43.10,'fr','italy',1,'tuz kereste','yag baharat'],
['bar','Barselona',2.19,41.37,'es','iberia',2,'demir kumas','baharat mercan ipek'],
['val','Valensiya',-.32,39.45,'es','iberia',2,'ipek yag','bugday bakir'],
['mlg','Malaga',-4.42,36.70,'es','iberia',2,'sarap yag','baharat bugday'],
['sep','Septe',-5.30,35.89,'pt','iberia',1,'tuz bakir','bugday kumas']
].map(a=>({id:a[0],n:a[1],lon:a[2],lat:a[3],nat:a[4],style:a[5],size:a[6],cheap:a[7].split(' '),dear:a[8].split(' ')}));
export const CLS=['','Kıyı teknesi','Küçük ticaret gemisi','Hafif korsan gemisi','Orta savaş gemisi','Kadırga','Büyük kadırga','Baştarda','Kalyon','Ağır ticaret gemisi','Büyük savaş gemisi'];
// t: g=kürekli, r=yuvarlak yelkenli ; m: direkler [x(-.5..+.5), boy çarpanı, L latin / S kare]
const s=(id,n,nat,cls,L,B,t,oars,m,guns,crew,hp,cargo,spd,turn,sea,price,fame,x={})=>({id,n,nat,cls,L,B,t,oars,m,guns,crew,hp,cargo,spd,turn,sea,price,fame,...x});
const L1=[[.08,.62,'L']],L2=[[.02,.60,'L'],[.33,.42,'L']],C3=[[.0,.74,'S'],[.33,.55,'S'],[-.34,.46,'L']],CL=[[.10,.80,'L'],[-.24,.60,'L']],C4=[[.02,.74,'S'],[.33,.58,'S'],[-.26,.5,'L'],[-.42,.38,'L']];
export const SHIPS=[
// Kuzey Afrika / Barbaros
s('feluka','Feluka','ka',1,11,3,'g',3,[[.05,.75,'L']],1,14,60,14,12.4,.62,.45,450,0),
s('tartana','Tartana','ka',2,15,4.6,'r',0,[[.08,.85,'L']],2,18,95,55,11.6,.42,.6,1100,0,{low:1}),
s('firkate','Fırkate','ka',3,20,3.6,'g',12,L1,3,50,120,24,13.2,.55,.5,2300,8,{low:1}),
s('kalyata','Kalyata','ka',4,30,4.4,'g',19,L1,5,100,190,38,12.3,.47,.55,5200,20),
s('kadirgaka','Mağrip kadırgası','ka',5,37,5.3,'g',23,L1,7,150,290,55,10.4,.39,.6,10500,45),
// Osmanlı
s('kayik','Kayık','os',1,10,2.7,'g',4,[[.05,.7,'L']],0,12,55,10,12.6,.66,.4,400,0),
s('cektirme','Osmanlı çektirmesi','os',4,28,4.7,'g',16,L1,6,95,215,45,12.1,.46,.6,6200,22,{kiosk:1}),
s('karamursel','Karamürsel','os',2,14,4.4,'r',0,[[.1,.85,'L'],[-.25,.55,'L']],2,18,95,50,11.6,.43,.55,1050,0,{low:1}),
s('kadirga','Osmanlı kadırgası','os',5,39.6,5.7,'g',25,L1,8,170,320,55,10.5,.38,.6,12000,50,{kiosk:1}),
s('mavna','Mavna','os',6,42,8,'g',26,L2,24,240,480,150,8.8,.27,.72,24000,95,{kiosk:1}),
s('bastarda','Baştarda','os',7,48,6.4,'g',28,L2,13,290,470,80,10.3,.34,.66,30000,130,{kiosk:2,gilt:1}),
s('barca','Barça','os',9,28,8.8,'r',0,C3,10,75,360,240,7.9,.24,.85,15500,40),
s('goke','Göke','os',10,42,12,'r',0,C4,38,330,850,260,7.7,.17,.95,64000,230,{castle:1.15}),
// İspanya
s('carabela','Carabela latina','es',2,20,6.8,'r',0,CL,4,28,150,80,11.4,.40,.8,2800,5),
s('galeraes','Galera','es',5,41,5.4,'g',24,L1,8,190,340,50,10.2,.36,.6,12500,55,{box:1}),
s('naoes','Nao','es',9,27,8.4,'r',0,C3,14,80,390,230,8.0,.25,.9,17000,45),
s('galeon','Galeón','es',8,37,9.2,'r',0,C3,30,210,680,220,8.8,.23,.95,46000,170,{galleon:1}),
// Venedik
s('sottile','Galea sottile','ve',5,42,5.1,'g',25,L1,7,185,310,48,10.6,.38,.6,13000,55,{tent:1}),
s('grossa','Galea grossa da mercato','ve',6,45,7.8,'g',24,L2,16,210,520,260,9.4,.25,.78,29000,95,{tent:1}),
s('lanterna','Galea lanterna','ve',7,48,6.2,'g',28,L2,13,280,480,75,10.2,.33,.66,31000,130,{tent:1,gilt:1}),
s('cocca','Cocca veneziana','ve',9,28,9,'r',0,C3,12,75,400,260,7.7,.23,.88,17500,45),
s('trabaccolo','Barca adriatica','ve',2,14,4.6,'r',0,[[.1,.8,'L']],1,15,90,60,11.4,.42,.55,1000,0,{low:1}),
// Ceneviz
s('leudo','Leudo','ge',2,14,4.4,'r',0,[[.12,.85,'L']],1,14,85,55,11.6,.44,.55,950,0,{low:1}),
s('galeage','Galea genovese','ge',5,41,5.2,'g',24,L1,7,185,315,50,10.4,.37,.6,12800,55,{box:1}),
s('caracca','Caracca genovese','ge',9,36,11,'r',0,C3,20,130,620,380,7.3,.19,.95,33000,90,{castle:1.1}),
// Fransa
s('galerefr','Galère','fr',5,41,5.3,'g',24,L1,8,185,325,50,10.3,.37,.6,12500,55,{tent:1}),
s('nef','Nef','fr',9,28,8.8,'r',0,C3,14,85,400,230,7.9,.24,.9,17000,45),
s('grande','Grande nef','fr',10,43,12.5,'r',0,C4,40,330,880,280,7.3,.17,.96,66000,240,{castle:1.2}),
// Portekiz
s('caravelapt','Caravela redonda','pt',4,24,6.6,'r',0,[[.34,.52,'S'],[.09,.70,'L'],[-.15,.56,'L'],[-.36,.42,'L']],10,55,240,110,11.0,.37,.9,7600,25),
s('nau','Nau','pt',9,34,10.4,'r',0,C3,24,150,600,360,7.9,.21,.96,34000,95,{castle:1.05}),
// İngiltere
s('balinger','Balinger','en',4,20,5.6,'r',0,[[.04,.8,'S'],[-.3,.5,'L']],8,50,210,90,10.9,.38,.88,6200,20),
s('carracken','Carrack','en',9,33,9.8,'r',0,C3,26,150,590,300,7.9,.21,.96,33000,90),
s('greatship','Great ship','en',10,50,14.2,'r',0,C4,44,400,980,280,7.3,.16,.97,74000,260,{castle:1.32}),
// Memlük
s('sanbuk','Sanbuk','me',2,17,5,'r',0,[[.12,.9,'L'],[-.26,.6,'L']],2,22,115,75,11.9,.42,.65,1500,0,{low:1,dhow:1}),
s('gurab','Gurâb','me',5,37,5.2,'g',22,L2,7,160,300,60,10.2,.36,.62,11500,48,{kiosk:1}),
s('tarida','Tarîda','me',6,38,7.4,'g',18,L2,10,170,400,240,8.5,.27,.74,19500,70),
// Şövalyeler
s('galerasv','Şövalye kadırgası','sv',5,42,5.4,'g',25,L1,9,205,350,48,10.5,.37,.62,14000,65,{box:1,gilt:1}),
s('caraccasv','Santa Maria karakası','sv',10,42,12.4,'r',0,C4,40,320,900,300,7.2,.16,.97,68000,240,{castle:1.2})
];
export const SPEC=Object.fromEntries(SHIPS.map(x=>[x.id,x]));
// devlet başına görünen gemiler (tüccar, savaş)
export const POOL={os:[['karamursel','barca'],['cektirme','kadirga','kadirga','mavna','bastarda','goke']],es:[['carabela','naoes'],['galeraes','galeraes','galeon']],ve:[['trabaccolo','cocca','grossa'],['sottile','sottile','lanterna']],ge:[['leudo','caracca'],['galeage']],fr:[['nef','leudo'],['galerefr','grande']],pt:[['nau','caravelapt'],['caravelapt','nau']],en:[['carracken','balinger'],['balinger','greatship']],me:[['sanbuk','tarida'],['gurab']],ka:[['tartana','feluka'],['firkate','kalyata','kadirgaka']],sv:[['carabela'],['galerasv','galerasv','caraccasv']],pr:[[],['feluka','firkate','firkate','kalyata']]};
// Tarih: [yıl, ay, metin, etki]
export const HIST=[
[1470,1,'Midilli’de sipahi Yakup Ağa’nın oğulları büyüyor: İshak, Oruç, Hızır ve İlyas. Hızır, ileride Hayreddin diye anılacak. (Doğum yılı kaynaklarda 1466 ile 1483 arasında değişir.)'],
[1480,5,'Osmanlı donanması Rodos’u kuşattı fakat alamadı.'],
[1492,1,'Gırnata düştü. Endülüs’ten kaçan binlerce kişi Kuzey Afrika’ya sığınıyor.'],
[1499,8,'Osmanlı–Venedik savaşı: Sapienza deniz savaşı. Kemal Reis’in ünü bütün Akdeniz’e yayıldı.'],
[1504,3,'Hızır Reis küçük bir gemiyle Cezayir kıyılarında. Deniz açık, rüzgâr senin.'],
[1509,5,'İspanya Vahran’ı ele geçirdi.',{own:{ora:'es'}}],
[1510,1,'İspanya Becâye’yi aldı.',{own:{bec:'es'}}],
[1510,7,'İspanya Trablusgarp’ı ele geçirdi.',{own:{tra:'es'}}],
[1512,4,'Yavuz Sultan Selim tahta çıktı.'],
[1516,8,'Oruç Reis Cezayir’e hâkim oldu. Osmanlı–Memlük savaşı başladı; Mercidabık’ta Osmanlı galip.',{war:[['os','me',-1]],own:{bey:'os'}}],
[1517,1,'Ridaniye: Mısır Osmanlı idaresine geçti. Memlük Devleti sona erdi.',{own:{isk:'os'},end:'me'}],
[1518,5,'Oruç Reis Tilimsan yolunda şehit düştü.'],
[1519,10,'Cezayir halkı İstanbul’a mektup yazıp Osmanlı himayesi istedi.',{war:[['os','ka',1]]}],
[1520,9,'Kanuni Sultan Süleyman tahta çıktı.'],
[1522,12,'Rodos fethedildi. Şövalyeler adadan ayrılıyor.',{own:{rod:'os'}}],
[1528,9,'Andrea Doria Fransa’dan ayrılıp İspanya’nın hizmetine girdi.',{war:[['ge','es',1],['ge','os',-1],['ge','ka',-1]]}],
[1530,3,'V. Karl, Malta ile Trablusgarp’ı şövalyelere verdi.',{own:{mal:'sv',tra:'sv'}}],
[1534,8,'Tunus Osmanlı donanmasınca alındı.',{own:{tun:'os'}}],
[1535,7,'V. Karl büyük bir donanmayla Tunus’u ele geçirdi.',{own:{tun:'es'}}],
[1536,2,'Osmanlı ile Fransa arasında yakınlaşma.',{war:[['os','fr',1]]}],
[1537,8,'Osmanlı–Venedik savaşı: Korfu kuşatıldı, alınamadı.',{war:[['os','ve',-1]]}],
[1538,9,'Preveze Deniz Savaşı: Barbaros, Andrea Doria’nın müttefik donanmasını yendi.'],
[1540,10,'Osmanlı–Venedik barışı.',{war:[['os','ve',0]]}],
[1541,10,'V. Karl’ın Cezayir seferi fırtınada dağıldı.'],
[1543,8,'Osmanlı–Fransız donanması Nice önünde; donanma kışı Tulon’da geçirdi.'],
[1546,7,'Tarihte Barbaros Hayreddin Paşa bu ay İstanbul’da vefat etti; türbesi Beşiktaş’tadır. Malta Kuşatması 1565’te, ondan 19 yıl sonradır. Oyunun denizi sana açık kalmaya devam ediyor.']
];
// sancak ve yelken resimleri
export function drawFlag(g,w,h,k){const f=(c,x=0,y=0,a=w,b=h)=>{g.fillStyle=c;g.fillRect(x,y,a,b)},cr=(x,y,r,c,bg)=>{g.fillStyle=c;g.beginPath();g.arc(x,y,r,0,7);g.fill();g.fillStyle=bg;g.beginPath();g.arc(x+r*.36,y,r*.78,0,7);g.fill()},cross=(c,t=.18)=>{f(c,w*(.5-t*h/w/2),0,t*h,h);f(c,0,h*(.5-t/2),w,h*t)};
 if(k=='os'){f('#b01813');for(const x of[.22,.5,.78])cr(w*x,h/2,h*.2,'#f6ecd4','#b01813')}
 else if(k=='pl'){f('#1f6a48');cr(w*.3,h*.5,h*.24,'#f6ecd4','#1f6a48');g.strokeStyle='#f6ecd4';g.lineWidth=h*.05;g.beginPath();g.moveTo(w*.55,h*.8);g.lineTo(w*.88,h*.16);g.moveTo(w*.62,h*.16);g.lineTo(w*.92,h*.8);g.stroke();g.fillStyle='#d9a441';g.fillRect(0,0,w,h*.06);g.fillRect(0,h*.94,w,h*.06)}
 else if(k=='es'){f('#f4efe0');g.strokeStyle='#b3201c';g.lineWidth=h*.13;for(const a of[[0,0,w,h],[0,h,w,0]]){g.beginPath();g.moveTo(a[0],a[1]);g.lineTo(a[2],a[3]);g.stroke()}g.lineWidth=h*.06;for(const x of[.25,.4,.6,.75]){g.beginPath();g.moveTo(w*x-h*.09,h*(1-x)-h*.02+(x-.5)*h*.0);g.lineTo(w*x+h*.05,h*(1-x)+h*.12);g.moveTo(w*x-h*.09,h*x+h*.02);g.lineTo(w*x+h*.05,h*x-h*.12);g.stroke()}}
 else if(k=='ve'){f('#8a1228');f('#d9a441',0,0,w,h*.07);f('#d9a441',0,h*.93,w,h*.07);const pl=(P,c)=>{g.fillStyle=c;g.beginPath();P.forEach((p,i)=>g[i?'lineTo':'moveTo'](w*(.14+p[0]*.72),h*(.04+p[1]*.98)));g.closePath();g.fill()};pl([[.20,.42],[.14,.50],[.16,.58],[.24,.60],[.30,.56],[.34,.62],[.30,.80],[.26,.86],[.36,.86],[.42,.66],[.56,.66],[.60,.72],[.56,.86],[.66,.86],[.70,.68],[.74,.60],[.84,.52],[.86,.34],[.80,.28],[.82,.40],[.76,.50],[.68,.46],[.46,.46],[.38,.34],[.30,.28],[.22,.32]],'#e3b04a');pl([[.42,.50],[.44,.24],[.60,.08],[.86,.10],[.72,.17],[.80,.22],[.67,.26],[.72,.32],[.58,.35],[.57,.50]],'#f0c868');f('#f4ecd8',w*.2,h*.72,w*.07,h*.13)}
 else if(k=='ge'||k=='en'){f('#f5f2e8');cross('#b81c1c',k=='en'?.16:.22)}
 else if(k=='fr'){f('#1f3f94');g.fillStyle='#e6c04a';for(const[x,y]of[[.3,.32],[.7,.32],[.5,.72]]){g.beginPath();g.ellipse(w*x,h*y,h*.05,h*.15,0,0,7);g.fill();for(const q of[-1,1]){g.beginPath();g.ellipse(w*x+q*h*.09,h*y,h*.035,h*.11,q*.6,0,7);g.fill()}g.fillRect(w*x-h*.11,h*y+h*.05,h*.22,h*.035)}}
 else if(k=='pt'){f('#f5f2e8');g.fillStyle='#b81c1c';const c=[w/2,h/2],r=h*.36;for(let i=0;i<4;i++){g.save();g.translate(...c);g.rotate(i*Math.PI/2);g.beginPath();g.moveTo(-h*.05,0);g.lineTo(-h*.13,-r);g.lineTo(h*.13,-r);g.lineTo(h*.05,0);g.fill();g.restore()}f('#f5f2e8',w/2-h*.02,h*.25,h*.04,h*.5);f('#f5f2e8',w/2-h*.25,h*.48,h*.5,h*.04)}
 else if(k=='me'){f('#d9bf35');g.fillStyle='#7a1f1f';g.beginPath();g.arc(w/2,h/2,h*.27,0,7);g.fill();g.fillStyle='#f2e8c0';g.fillRect(w*.5-h*.15,h*.36,h*.3,h*.07);g.beginPath();g.moveTo(w*.5-h*.11,h*.46);g.lineTo(w*.5+h*.11,h*.46);g.lineTo(w*.5+h*.04,h*.66);g.lineTo(w*.5-h*.04,h*.66);g.fill()}
 else if(k=='sv'){f('#b81818');cross('#f5f2e8',.2)}
 else if(k=='ka'){f('#2f7a6a');f('#e8dcb0',0,h*.33,w,h*.33);cr(w*.45,h*.5,h*.13,'#a32020','#e8dcb0')}
 else{f('#26221e');g.fillStyle='#b8a888';g.beginPath();g.moveTo(w*.2,h*.7);g.quadraticCurveTo(w*.5,h*.1,w*.85,h*.35);g.quadraticCurveTo(w*.55,h*.35,w*.28,h*.8);g.fill()}
}
