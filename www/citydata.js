// 31 şehrin kimliği. lm: [anıt, a(kıyı boyu), b(içeri), dönüş, seçenek]; hl: tepeler [a,b,ra,rb,yükseklik]; sl: genel eğim
const T={
 ottoman:{mix:[['os1',4],['os3',4],['os2',3],['os4',2.2],['os5',.5]],wall:['#d9b48a','#c98f6a','#e6d6b4','#b7694f','#cfa35f','#a9b09a','#d8c4a4','#8f6a4c'],roof:['#a94f30','#b65a36','#97452b','#a65a3c'],tr:[4,4,4,0,1,3],wc:'#c4ad88',wm:8,wk:'sq',pv:'#b5a688'},
 maghreb:{mix:[['ma1',4],['ma3',4],['ma2',2.6],['ma4',3],['ma5',.7],['ma6',.4]],wall:['#f6f1e4','#efe6d2','#f9f6ee','#e9dec6','#f1ead8','#e4ecec'],roof:['#a5532f'],tr:[5,5,4,3,3],wc:'#e0d2b2',wm:1,wk:'sq',mp:1,pv:'#cbbd9c'},
 venice:{mix:[['ve1',4],['ve3',3.4],['ve2',2.6],['ve4',1.6],['ve5',2]],wall:['#c4714f','#d6a06a','#b85a44','#e2c496','#cf8a6a','#d9b9a0','#a8563f','#e6d6bc'],roof:['#a8502f','#b45c38','#9a4a2e'],tr:[4,3,2],wc:'#b8694e',wm:3,wk:'sq',pv:'#c2b7a0'},
 italy:{mix:[['it1',4],['it2',3.4],['it3',2.2],['it4',2.6],['it5',.35]],wall:['#e0b77e','#d99a6c','#ead3a4','#c9825f','#e8c7a0','#d8a890','#c7b48e','#e9dcc0'],roof:['#b0573a','#bb6440','#a04b30','#b87048'],tr:[4,2,2,3,1],wc:'#c2ae88',wm:2,wk:'round',pv:'#b9aa8a'},
 iberia:{mix:[['ib1',4],['ib3',4],['ib2',2.2],['ib4',1.6],['it5',.25]],wall:['#efe2c4','#e4cfa2','#f3ecd8','#d8b98a','#dcae7c','#eadbb8'],roof:['#b4603c','#a9532f','#bf7048'],tr:[4,2,3,5,2],wc:'#c9b080',wm:2,wk:'sq',pv:'#bcab88'},
 mamluk:{mix:[['mm1',4],['mm3',4],['mm2',2.6],['mm4',2.6],['mm5',.5]],wall:['#dcc391','#d1b27c','#e6d3a6','#c9a872','#dfc79c','#ead9b4'],roof:['#a5532f'],tr:[5,5,5,3],wc:'#d8be8a',wm:2,wk:'round',mp:1,pv:'#cdb98e'}
};
const c=(t,o)=>({...T[t],lm:[],hl:[],sl:.05,...o});
export const CITY={
 // Yedi tepeli İstanbul: Ayasofya, Fatih, Topkapı, Galata kulesi, Bozdoğan kemeri, kuşaklı surlar
 ist:c('ottoman',{mt:.42,sl:.055,hl:[[-92,62,44,44,13],[-28,70,38,40,15],[44,78,40,40,16],[104,54,42,40,14],[8,122,60,36,15]],lm:[['ayasofya',-30,66,0],['fatih',50,84,.06],['topkapi',-104,52,.12],['kemer',8,118,0,{np:1}],['camiOs',112,56,-.1],['camiOs',-72,108,.2],['galata',92,104,0]],wh:8.5,cap:0}),
 gel:c('ottoman',{sl:.07,hl:[[-40,55,30,30,9]],lm:[['camiOs',10,44,0],['kale',-44,46,0,{w:30,d:26,h:9,t:'sq'}],['fener',70,10,0,{np:1}]]}),
 izm:c('ottoman',{sl:.03,hl:[[10,98,52,34,34]],lm:[['kale',10,96,0,{w:50,d:34,h:9,k:1}],['camiOs',-44,42,.1],['camiOs',48,46,-.1],['kale',84,16,0,{w:24,d:22,h:8,k:0,t:'sq'}]],wall:['#e6d6b4','#d9b48a','#c98f6a','#efe2c8','#a9b09a']}),
 mid:c('ottoman',{sl:.06,hl:[[46,44,34,34,16]],lm:[['kale',46,42,0,{w:46,d:36,h:10}],['camiOs',-22,40,.1]],mix:[['os1',3],['os3',3],['it4',3],['it1',2]],wc:'#b9a88a',wm:2,wk:'round'}),
 pre:c('ottoman',{sl:.02,hl:[],lm:[['kale',-46,26,0,{w:36,d:30,h:9}],['camiOs',18,42,0]],mix:[['os3',4],['os1',3],['it4',2]],tr:[2,4,3,1]}),
 // Cezayir: denizden tepeye tırmanan beyaz Kasba
 cez:c('maghreb',{sl:.17,hl:[[14,112,64,40,13]],lm:[['kasba',22,106,0],['camiMa',-44,30,0],['camiMa',58,50,.1,{}],['fener',-98,8,0,{np:1}]],wh:8,mix:[['ma1',4],['ma3',4.4],['ma2',2.8],['ma4',3],['ma5',.6]]}),
 bec:c('maghreb',{sl:.15,hl:[[-30,76,40,30,14]],lm:[['kasba',-26,56,0],['camiMa',36,34,0]],wall:['#f1e8d2','#e6d8b8','#f6f1e4','#dccba6'],roof:['#a5532f'],mix:[['ma1',3],['ma3',3],['ma4',3],['it4',1.4]]}),
 ora:c('maghreb',{sl:.09,hl:[[44,70,34,34,22]],lm:[['kale',44,62,0,{w:36,d:30,h:10,c:'#c9a878',t:'sq'}],['camiMa',-28,38,0]],wall:['#e6cfa2','#d9b988','#f0e4c8','#e2c493'],wc:'#c8a674'}),
 cer:c('maghreb',{mt:.12,sl:.012,lm:[['kale',44,22,0,{w:40,d:34,h:8,c:'#d8bd8a',t:'round'}],['camiMa',-26,40,0]],mix:[['ma5',3.4],['ma6',2.4],['ma3',4],['ma1',1.4]],tr:[5,5,5,5,3],walls:0}),
 tun:c('maghreb',{mt:.35,sl:.04,hl:[[60,84,38,36,12]],lm:[['zeytuna',0,46,0],['kasba',66,76,-.1],['camiMa',-68,40,.1]],wall:['#f4ecd8','#ecdfc2','#f8f4ea','#e2d2ae'],mix:[['ma1',4],['ma2',3],['ma4',3],['ma5',1.6],['ma3',3]]}),
 tra:c('maghreb',{mt:.15,sl:.015,lm:[['kirmizi',46,28,0],['camiMa',-30,40,0]],wall:['#efe0c0','#e2c89c','#f4ead2','#d8b98a'],mix:[['ma3',4],['ma5',2.4],['ma1',3],['ma6',1.4]],tr:[5,5,5,3]}),
 // İskenderiye: düz kumsal, Kayıtbay kalesi, Diokletianus sütunu, dikilitaşlar
 isk:c('mamluk',{mt:.10,sl:.012,hl:[[62,92,30,26,6]],lm:[['kayitbay',-112,26,0],['camiMe',4,48,0],['camiMe',66,46,.12],['pompey',62,96,0],['dikilitas',-52,28,0],['camiMe',-54,92,-.1]],mix:[['mm1',4],['mm2',3],['mm3',4],['mm4',2.6],['mm5',.6]]}),
 bey:c('mamluk',{sl:.10,hl:[[-30,86,60,30,12]],lm:[['camiMe',12,46,0],['kale',-66,24,0,{w:36,d:30,h:10,c:'#c9b083',t:'sq'}],['gotik',62,58,.05,{t:0,c:'#d8c294',r:'#c9b083'}]],mix:[['mm1',4],['mm3',4],['mm4',3],['it4',1.6]],tr:[2,4,5,2,3]}),
 // Venedik: kanallar, San Marco, Doge sarayı, çan kulesi, tersane
 ven:c('venice',{mt:.05,sl:.0,hl:[],walls:0,lm:[['doge',-40,36,0],['sanmarco',-6,64,0],['campanile',30,38,0],['sutunlar',-4,19,0,{np:1}],['saatkule',34,68,0],['arsenal',-124,44,0],['gotik',104,66,0,{c:'#b8694e',m:3,t:1,h:38,sc:'#5f8a74'}],['kilise',72,28,0,{c:'#e6dcc8',m:2,h:30,dome:'#93a29c'}],['kilise',-74,98,.1,{c:'#b8694e',m:3,h:28}]],canals:[[[60,20,13],[62,44,13],[52,62,13],[58,84,13],[86,96,13],[120,98,13]],[[-86,20,6],[-84,50,6],[-88,76,6],[-72,84,6]],[[52,102,6],[20,96,6],[-10,100,6],[-40,96,6],[-62,84,6]]]}),
 kan:c('venice',{sl:.05,hl:[[0,84,60,30,7]],lm:[['kale',-74,20,0,{w:32,d:28,h:10,c:'#d2b98c'}],['lonca',20,34,0],['kilise',58,52,0,{c:'#e0cda4',m:2}],['gotik',-20,74,0,{t:1,c:'#dcc79c',h:26}]],mix:[['ve5',3],['ve1',2],['it1',3],['it4',3],['ve3',2]],wall:['#e6cfa2','#d6a06a','#efdfbe','#c98a64','#e2c496'],wc:'#cfb688',wm:2,wk:'round'}),
 mag:c('venice',{mt:.4,sl:.015,lm:[['gotik',8,56,0,{t:2,h:30,sp:0,c:'#dcc594'}],['kale',-68,22,0,{w:40,d:32,h:11,c:'#d2b67e'}],['lonca',62,40,0,{}]],mix:[['ib3',3],['it4',3],['ve5',2],['mm3',2],['ib1',2]],wall:['#e6d0a0','#dcc08a','#efe0bc','#cfae78'],wc:'#d4b880',wm:2,wk:'round',wh:9,tr:[5,4,3,2]}),
 kor:c('venice',{sl:.06,hl:[[-52,30,24,26,24],[-16,46,18,20,17]],lm:[['kale',-50,30,0,{w:36,d:30,h:9}],['kilise',28,36,0,{c:'#e6cfa2',h:26}]],mix:[['ve1',3],['ve3',3],['it2',3],['it1',3]],wc:'#c2ae88',wm:2,wk:'round',tr:[4,4,2,1]}),
 // Rodos: şövalye kenti, ada ağzında yel değirmenleri
 rod:c('iberia',{sl:.075,hl:[[44,84,44,34,9]],lm:[['kale',46,80,0,{w:58,d:44,h:14,c:'#cdb283',t:'round'}],['yeldeg',-78,4,.0,{np:1}],['gotik',-24,56,0,{t:1,h:24,sp:0,c:'#d2ba8a'}],['lonca',18,28,0]],mix:[['ib3',4],['ib1',3],['ib2',3],['it5',.5],['ib4',1]],wall:['#dcc594','#e6d3a6','#cfb27c','#eadbb8'],wc:'#c8ad7c',wk:'round',wh:10,mp:1}),
 mal:c('iberia',{sl:.05,hl:[[-28,34,34,30,13]],lm:[['kale',-28,32,0,{w:44,d:34,h:12,c:'#dcc08a',t:'sq'}],['kilise',34,38,0,{c:'#e2c994',m:2,dome:'#c98a64',h:20}]],mix:[['ib3',4],['mm3',3],['ma3',2],['ib1',2]],wall:['#e2c994','#d8ba80','#ecdcb4'],wc:'#dcc08a',tr:[3,5,2]}),
 // Barselona: Santa Maria del Mar, Drassanes tersaneleri
 bar:c('iberia',{mt:.6,sl:.03,hl:[[-92,60,34,40,26]],lm:[['gotik',10,58,0,{t:2,h:33,oct:1,sp:0,c:'#c9b48c'}],['arsenal',-58,24,0,{}],['kale',-92,64,0,{w:32,d:28,h:9,t:'sq'}],['lonca',46,28,0],['kilise',74,64,0,{c:'#c9b48c',m:2,h:30}]],mix:[['ib2',3.4],['ib1',3],['it2',2.6],['ib3',3],['it5',.7]],wall:['#d8c096','#c9a878','#e6d4ae','#c7946a','#e0b88a']}),
 val:c('iberia',{mt:.3,sl:.01,lm:[['gotik',0,58,0,{t:1,oct:1,h:42,sp:0,c:'#c79a68',dome:'#2f5a8a'}],['lonca',44,34,0],['kale',-60,38,0,{w:28,d:20,h:15,t:'round',c:'#d8c49a',k:0}],['kilise',72,74,0,{dome:'#2f5a8a',c:'#e2c08a'}]],tr:[5,3,0,3,2],wall:['#efe2c4','#e8c78e','#dca46c','#f3ecd8','#d9b27a']}),
 // Malaga: denizden tepeye Alcazaba ve Gibralfaro
 mlg:c('iberia',{sl:.03,hl:[[52,70,36,40,30]],lm:[['kasba',50,52,0,{}],['kale',54,102,0,{w:36,d:26,h:9,t:'sq',c:'#c08a5a',k:0}],['kilise',-24,46,0,{c:'#f0e6cc',h:26}],['camiMa',-64,56,.1]],wall:['#f6f0e0','#efe2c4','#e9cf9c','#f8f4ea','#d9a878'],mix:[['ib1',4],['ib3',4],['ma1',1.6],['ib4',2],['ma3',1.4]],wc:'#c49463',tr:[5,4,2,3]}),
 sep:c('iberia',{sl:.05,hl:[[-40,60,30,34,20]],lm:[['kale',-38,56,0,{w:36,d:30,h:10,t:'sq',c:'#cbb288'}],['kilise',26,36,0,{c:'#f4eee0',h:20}]],wall:['#f6f1e4','#eadbb8','#f2e6cc'],mix:[['ib3',4],['ib1',3],['ma3',2.4]]}),
 // Ceneviz: amfi tepe, siyah-beyaz çizgili San Lorenzo, Lanterna
 cen:c('italy',{sl:.13,hl:[[0,132,120,44,24]],lm:[['lanterna',-132,14,0],['gotik',10,54,0,{m:10,c:'#ffffff',t:1,h:34,r:'#7a8086',sc:'#7a8086'}],['kale',62,112,0,{w:38,d:30,h:10,c:'#b8a684'}],['lonca',-56,34,0],['kilise',86,52,0,{m:10,c:'#ffffff',h:28}],['kilise',-60,98,0,{c:'#d9a07a',h:26}]],mix:[['it2',5],['it1',3],['it3',2.4],['it5',1.3],['it4',1.4]]}),
 // Napoli: beş kuleli Castel Nuovo, tepede Sant’Elmo
 nap:c('italy',{sl:.09,hl:[[-70,118,60,40,30]],lm:[['castelnuovo',-52,32,0],['kale',-70,116,0,{w:48,d:32,h:10,c:'#c9ae7c'}],['kale',-138,16,0,{w:34,d:28,h:11,c:'#d2b67e',t:'sq'}],['gotik',40,62,0,{t:2,h:30,c:'#dcb888',m:1}],['kilise',96,44,0,{c:'#e6c48e',dome:'#4a7a5a',h:28}],['kilise',8,104,0,{c:'#d99a6c',h:24}]],wall:['#e2b070','#d98a5c','#ecd09a','#c9745a','#e6c090','#dcae9a']}),
 pal:c('italy',{sl:.035,hl:[[50,96,50,30,8]],lm:[['gotik',-14,62,0,{t:2,h:32,c:'#d8b478',m:9,dome:'#8a9a94'}],['cinili',52,70,0],['kale',-80,24,0,{w:34,d:30,h:10,c:'#cda870'}],['kilise',56,28,0,{c:'#e2c08a',dome:'#b0563c',h:22}]],wall:['#e6c28a','#dca06c','#efdcae','#cf9468','#e2cfa8'],tr:[5,4,2,3,5]}),
 mes:c('italy',{sl:.11,hl:[[20,96,70,34,18]],lm:[['gotik',-10,44,0,{t:1,h:32,c:'#dcc49a',m:9}],['kale',52,86,0,{w:36,d:28,h:9}],['fener',-92,10,0,{np:1}],['lonca',44,30,0]]}),
 cag:c('italy',{sl:.05,hl:[[0,62,44,34,26]],lm:[['kale',0,62,0,{w:50,d:34,h:11,c:'#e0cfa8',t:'sq'}],['kilise',-44,34,0,{c:'#e6d2a4',m:2,h:22}]],wall:['#efe0ba','#e2c89a','#dcae80','#f2e8d0'],tr:[5,2,3]}),
 bas:c('italy',{sl:.10,hl:[[-28,40,28,28,12]],lm:[['kale',-28,38,0,{w:42,d:32,h:12,c:'#c4ab80'}],['kilise',28,34,0,{c:'#e6c48e',h:26}]],mix:[['it2',5],['it1',4],['it3',1]]}),
 // Provence: açık kireçtaşı
 mar:c('italy',{sl:.045,hl:[[-66,72,36,40,34]],lm:[['kilise',-66,72,0,{c:'#e2d6bc',m:2,h:22}],['kale',-84,20,0,{w:34,d:32,h:11,c:'#d8c7a4',t:'sq'}],['kale',78,20,0,{w:24,d:22,h:14,c:'#d2bf98',k:0}],['gotik',22,60,0,{t:1,h:28,c:'#dccfb2'}],['yeldeg',18,98,0,{np:1}]],mix:[['it1',4],['it4',4],['it2',3],['it3',2]],wall:['#e6dcc4','#dccba6','#efe6d0','#d2b890','#e2c8a0'],roof:['#bb7048','#c47e54','#a85c3a'],tr:[2,2,4,3,1]}),
 tul:c('italy',{sl:.07,hl:[[0,100,80,36,20]],lm:[['kilise',6,42,0,{c:'#e0d2b4',m:2,h:24}],['kale',-50,20,0,{w:28,d:26,h:11,c:'#d2bf98',k:0}]],wall:['#e6dcc4','#dccba6','#e8cfa4','#d2b890'],roof:['#bb7048','#c47e54'],tr:[2,2,4,3]})
};

// ölçek: anıt ve tepe konumları şehir büyüdükçe birlikte açılır
const SZ=[0,[98,88],[146,126],[198,172]],KA=[0,1.16,1.24,1.26],KB=[0,1.18,1.25,1.27];
export function mkCity(p){const c=CITY[p.id],s=SZ[p.size],ka=KA[p.size],kb=KB[p.size];return{W:s[0],D:s[1],...c,sl:c.sl/1.12,hl:c.hl.map(t=>[t[0]*ka,t[1]*kb,t[2]*ka,t[3]*kb,t[4]*1.1]),lm:c.lm.map(l=>[l[0],l[1]*ka,Math.max(l[2],l[2]*kb),l[3],l[4]]),canals:c.canals&&c.canals.map(k=>k.map(q=>[q[0]*ka,q[1]*(q[1]>30?kb:1),q[2]]))}}
