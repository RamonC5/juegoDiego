extends RefCounted
## Relieve de autoría exclusivo de las aventuras de Coral. Las abscisas
## anteriores al acortamiento se proyectan exactamente una vez; el suelo
## está en coordenadas de la escena, incluso en los tramos sin rectángulo
## original. Cada extremo enlaza con la cota antigua.
##
## Parcela: id, capítulo, clase, x inicial/final de autoría, controles
## (fracción en X, desplazamiento Y desde bed), plataformas
## (fracción, top Y absoluto, anchura, material, desnivel de cubierta)
## y chorro opcional (fracción, vx, vy). Los controles son trazados
## independientes; no se repite una sucesión de dientes o puertas.
const PLOTS := [
	[
		[&"rompiente_coral",1,&"surf",5680.0,7800.0, [[0,0],[.18,-78],[.32,-116],[.53,-151],[.67,-107],[.83,-55],[1,0]],
			[[.74,611,212,&"rock",-4],[.88,551,230,&"rock",12]], []],
		[&"cala_terrazas",1,&"terraces",13400.0,15850.0, [[0,0],[.16,-70],[.29,-148],[.43,-145],[.63,-83],[.76,-132],[.90,-71],[1,0]], [], []],
		[&"paso_de_coral",2,&"ridge",18010.0,18910.0, [[0,0],[.22,-71],[.46,-160],[.65,-128],[.87,-45],[1,0]], [], []],
		[&"jardin_del_arco",2,&"arch",24200.0,26010.0, [[0,0],[.15,-100],[.29,-180],[.46,-64],[.58,28],[.77,-91],[.89,-112],[1,0]],
			[[.54,925,305,&"coral",17]], []],
		[&"jardin_orilla",2,&"terraces",30590.0,31490.0, [[0,0],[.24,-64],[.43,-132],[.72,-87],[1,0]], [], []],
		[&"cascada_de_burbujas",3,&"vent",45240.0,47015.0, [[0,0],[.13,-55],[.31,-159],[.52,-184],[.67,-134],[.84,-58],[1,0]],
			[[.20,610,204,&"rock",-8],[.37,554,198,&"rock",7]], [.72,15,-52]],
		[&"gruta_del_sotavento",3,&"arch",47420.0,49575.0, [[0,0],[.20,-82],[.36,-143],[.53,-99],[.70,38],[.86,-72],[1,0]],
			[[.85,905,290,&"coral",-14]], [.88,22,18]],
		[&"rocas_de_regreso",3,&"ridge",57500.0,58180.0, [[0,0],[.30,-94],[.56,-139],[.77,-62],[1,0]], [], []],
		[&"arrecife_final",3,&"terraces",64510.0,65770.0, [[0,0],[.18,-85],[.37,-142],[.55,-76],[.71,-105],[1,0]], [], []],
	],
	[
		[&"muelles_escalonados",1,&"docks",6430.0,7320.0, [[0,0],[.19,-70],[.41,-152],[.60,-123],[.80,-61],[1,0]],
			[[.20,612,200,&"wood",-7],[.61,549,216,&"wood",10]], []],
		[&"rada_del_elevador",1,&"basin",7660.0,9030.0, [[0,0],[.18,68],[.34,108],[.54,-28],[.72,91],[.88,45],[1,0]], [], []],
		[&"tablas_de_la_marea",1,&"docks",11180.0,12300.0, [[0,0],[.21,-81],[.43,-145],[.63,-87],[.90,-40],[1,0]],
			[[.16,609,194,&"wood",-4],[.40,543,200,&"wood",9]], []],
		[&"costillas_del_pecio",2,&"wreck_approach",18320.0,21040.0, [[0,0],[.14,-121],[.28,-62],[.46,102],[.58,118],[.73,-72],[.87,-191],[1,0]],
			[[.78,923,280,&"wood",-31]], [.49,-31,10]],
		[&"bodega_remanso",2,&"basin",21910.0,22820.0, [[0,0],[.21,82],[.48,115],[.69,-60],[1,0]], [], [.32,-18,0]],
		[&"arco_del_puerto",2,&"arch",24060.0,24800.0, [[0,0],[.27,-85],[.46,-110],[.72,-32],[1,0]],
			[[.54,940,258,&"rock",13]], []],
		[&"repisas_de_la_polea",3,&"terraces",48390.0,49290.0, [[0,0],[.18,-63],[.37,-205],[.59,-140],[.82,-70],[1,0]],
			[[.24,612,192,&"wood",-3],[.62,550,212,&"wood",11]], [.76,5,-56]],
		[&"puerta_del_remanso",3,&"vent",52230.0,52790.0, [[0,0],[.25,-75],[.50,-147],[.72,-66],[1,0]], [], [.61,-18,-39]],
	],
	[
		[&"acantilado_de_espuma",1,&"cliff",4130.0,5910.0, [[0,0],[.13,-68],[.28,56],[.49,143],[.64,113],[.82,-70],[1,0]], [[.60,867,258,&"rock",16]], []],
		[&"terrazas_del_descenso",1,&"basin",11880.0,12870.0, [[0,0],[.22,95],[.42,150],[.68,72],[.84,-60],[1,0]], [], []],
		[&"valle_de_abanicos",1,&"cliff",15110.0,16980.0, [[0,0],[.14,-85],[.28,-107],[.46,64],[.62,151],[.78,91],[.92,-43],[1,0]], [[.51,866,294,&"coral",-18]], []],
		[&"espolon_del_tiburon",2,&"ridge",22380.0,22770.0, [[0,0],[.28,71],[.57,112],[.77,55],[1,0]], [], []],
		[&"escalon_del_canon",2,&"basin",26345.0,26670.0, [[0,0],[.17,70],[.43,137],[.72,66],[1,0]], [], []],
		[&"boca_del_desfiladero",2,&"vent",34930.0,35320.0, [[0,0],[.32,88],[.62,113],[1,0]], [[.48,897,224,&"rock",8]], [.55,12,-47]],
		[&"repisa_del_faro",3,&"cliff",37145.0,37655.0, [[0,0],[.27,-79],[.50,73],[.76,104],[1,0]], [], []],
		[&"remanso_de_la_cueva",3,&"basin",50390.0,50770.0, [[0,0],[.26,76],[.57,124],[1,0]], [], []],
		[&"ascenso_final_del_faro",3,&"terraces",53280.0,54620.0, [[0,0],[.17,112],[.36,137],[.56,-78],[.73,-113],[.88,-58],[1,0]],
			[[.58,880,278,&"coral",17]], [.73,13,-59]],
	],
]
## V9 sustituye tramos de océano por paseos de costa. Estas parcelas
## conservan bajo el agua una geología distinta en las ensenadas nuevas.
## Las reservas, la colisión y la pintura siguen el mismo contrato V8.
const V9_PLOTS := [
	[
		[&"bajio_de_los_abanicos",1,&"terraces",6550.0,8110.0,
			[[0,0],[.14,-48],[.28,-140],[.43,-156],[.59,-60],[.71,80],[.86,37],[1,0]], [], [.58,12,-35]],
		[&"poza_del_regreso",3,&"basin",58900.0,59500.0,
			[[0,0],[.22,71],[.52,128],[.76,59],[1,0]], [], []],
	],
	[
		[&"boca_inclinada_del_astillero",1,&"basin",10280.0,10700.0,
			[[0,0],[.28,-73],[.48,62],[.73,93],[1,0]], [], []],
		[&"costillas_escalonadas_v9",2,&"wreck_approach",18320.0,20180.0,
			[[0,0],[.12,-80],[.29,-137],[.46,-30],[.57,98],[.68,105],[.83,-88],[1,0]],
			[[.74,937,234,&"wood",-17]], [.58,-26,13]],
		[&"salida_del_mirador",2,&"terraces",26720.0,27180.0,
			[[0,0],[.22,-52],[.48,-109],[.77,-51],[1,0]], [], []],
		[&"rocas_de_la_bocana",3,&"arch",43220.0,44160.0,
			[[0,0],[.22,-68],[.45,-142],[.64,75],[.79,70],[1,0]], [], []],
		[&"remanente_del_oleaje",3,&"vent",53220.0,54150.0,
			[[0,0],[.2,68],[.42,123],[.56,-46],[.77,-92],[1,0]], [], [.66,9,-50]],
	],
	[
		[&"escalones_de_la_escarpa",1,&"cliff",4430.0,6150.0,
			[[0,0],[.15,-100],[.28,-70],[.43,45],[.58,145],[.73,82],[.86,-61],[1,0]], [], []],
		[&"desfiladero_de_las_corrientes",2,&"basin",23180.0,23830.0,
			[[0,0],[.2,89],[.49,151],[.70,74],[.85,-62],[1,0]], [], [.48,-14,-44]],
	],
]

## Coordenadas compactadas de la bifurcación anterior, medidas en el
## inventario del último main. La elección antigua permanece físicamente
## intacta, y no se vincula al nuevo relieve.
const FORKS := [Vector2(11780,12420), Vector2(5665,6305), Vector2(12965,13754)]


## Rutas de auditoría horneadas desde las escenas reales (probe_coral_relief_routes.gd).
## Sólo datos compactados; el cliente no ejecuta la búsqueda de corredor.
const ROUTES := {
	&"acantilado_de_espuma":[
		Vector2(4178.000000000,1309.196044922), Vector2(4397.652343750,1341.588989258), Vector2(4470.869628906,1379.638549805),
		Vector2(4836.956542969,1430.859741211), Vector2(5056.608886719,1444.974975586), Vector2(5495.913085938,1346.000000000),
		Vector2(5862.000000000,1346.000000000),
	],
	&"arco_del_puerto":[
		Vector2(24108.000000000,863.000000000), Vector2(24394.222656250,863.000000000), Vector2(24608.888671875,906.000000000),
		Vector2(24752.000000000,1038.000000000),
	],
	&"arrecife_final":[
		Vector2(61213.000000000,1050.000000000), Vector2(61285.750000000,1038.000000000), Vector2(61722.250000000,994.000000000),
		Vector2(62013.250000000,996.131835938), Vector2(62086.000000000,1002.988220215), Vector2(62231.500000000,1038.000000000),
		Vector2(62304.250000000,978.000000000), Vector2(62377.000000000,950.000000000),
	],
	&"ascenso_final_del_faro":[
		Vector2(50523.000000000,1415.979736328), Vector2(50815.707031250,1418.014160156), Vector2(51327.941406250,1302.000000000),
		Vector2(51693.824218750,1237.488159180), Vector2(51767.000000000,1237.488159180),
	],
	&"boca_del_desfiladero":[
		Vector2(34978.000000000,1383.179321289), Vector2(35125.000000000,1428.185668945), Vector2(35272.000000000,1396.100830078),
	],
	&"bodega_remanso":[
		Vector2(21958.000000000,1383.829711914), Vector2(22180.000000000,1383.881713867), Vector2(22254.000000000,1302.000000000),
		Vector2(22402.000000000,1258.000000000), Vector2(22550.000000000,1214.000000000), Vector2(22698.000000000,1214.000000000),
		Vector2(22772.000000000,1237.000000000),
	],
	&"cala_terrazas":[
		Vector2(13448.000000000,1101.794799805), Vector2(13827.677734375,1101.794799805), Vector2(13903.613281250,1056.811279297),
		Vector2(13979.548828125,1038.000000000), Vector2(14207.354492188,1025.826538086), Vector2(14283.290039062,950.000000000),
		Vector2(14435.161132812,914.587951660), Vector2(14587.032226562,924.119506836), Vector2(14738.903320312,818.000000000),
		Vector2(15042.645507812,818.000000000), Vector2(15118.581054688,862.000000000), Vector2(15346.386718750,959.000000000),
		Vector2(15802.000000000,991.000000000),
	],
	&"cascada_de_burbujas":[
		Vector2(41943.000000000,1102.228881836), Vector2(42527.000000000,1038.114013672), Vector2(42819.000000000,1013.441772461),
		Vector2(43476.000000000,1103.085449219), Vector2(43622.000000000,994.000000000),
	],
	&"costillas_del_pecio":[
		Vector2(18368.000000000,1167.887573242), Vector2(18742.857421875,1126.000000000), Vector2(18892.800781250,1038.000000000),
		Vector2(19117.714843750,1038.000000000), Vector2(19267.656250000,950.000000000), Vector2(19567.542968750,950.000000000),
		Vector2(19642.513671875,994.000000000), Vector2(19792.457031250,1126.000000000), Vector2(20242.285156250,1126.000000000),
		Vector2(20617.142578125,1188.146850586), Vector2(20992.000000000,1188.146850586),
	],
	&"escalon_del_canon":[
		Vector2(26393.000000000,906.000000000), Vector2(26622.000000000,906.000000000),
	],
	&"espolon_del_tiburon":[
		Vector2(22428.000000000,906.000000000), Vector2(22575.000000000,862.000000000), Vector2(22648.500000000,774.000000000),
		Vector2(22722.000000000,774.000000000),
	],
	&"gruta_del_sotavento":[
		Vector2(44123.000000000,863.000000000), Vector2(44784.820312500,863.000000000), Vector2(45299.570312500,818.000000000),
		Vector2(45373.105468750,862.000000000), Vector2(45520.179687500,978.786987305), Vector2(45740.785156250,862.000000000),
		Vector2(46108.464843750,862.000000000), Vector2(46182.000000000,906.000000000),
	],
	&"jardin_del_arco":[
		Vector2(20903.000000000,863.000000000), Vector2(21573.695312500,863.000000000), Vector2(22020.826171875,906.000000000),
		Vector2(22095.347656250,1011.888732910), Vector2(22393.435546875,1084.318725586), Vector2(22617.000000000,1084.318725586),
	],
	&"jardin_orilla":[
		Vector2(27293.000000000,1043.622680664), Vector2(27658.455078125,1011.986206055), Vector2(27804.636718750,906.000000000),
		Vector2(28097.000000000,906.000000000),
	],
	&"muelles_escalonados":[
		Vector2(6478.000000000,800.000000000), Vector2(6694.545410156,783.020141602), Vector2(6766.727050781,774.000000000),
		Vector2(6911.090820312,730.000000000), Vector2(7272.000000000,730.000000000),
	],
	&"paso_de_coral":[
		Vector2(18058.000000000,1112.729980469), Vector2(18496.544921875,1126.000000000), Vector2(18642.726562500,1082.000000000),
		Vector2(18862.000000000,1082.000000000),
	],
	&"puerta_del_remanso":[
		Vector2(49298.000000000,1246.775756836), Vector2(49496.855468750,1171.927368164), Vector2(49762.000000000,1251.602905273),
	],
	&"rada_del_elevador":[
		Vector2(7708.000000000,1170.000000000), Vector2(7857.882324219,1038.000000000), Vector2(7932.823730469,906.000000000),
		Vector2(8082.706054688,862.000000000), Vector2(8757.176757812,862.000000000), Vector2(8982.000000000,862.000000000),
	],
	&"remanso_de_la_cueva":[
		Vector2(47633.000000000,862.000000000), Vector2(47775.000000000,818.000000000), Vector2(47846.000000000,730.000000000),
		Vector2(47917.000000000,730.000000000),
	],
	&"repisa_del_faro":[
		Vector2(37193.000000000,895.232299805), Vector2(37400.000000000,862.000000000), Vector2(37607.000000000,1038.000000000),
	],
	&"repisas_de_la_polea":[
		Vector2(45458.000000000,1243.390747070), Vector2(45750.363281250,1165.981323242), Vector2(45896.546875000,1152.855834961),
		Vector2(46188.910156250,1233.172729492), Vector2(46262.000000000,1233.172729492),
	],
	&"rocas_de_regreso":[
		Vector2(54203.000000000,1116.130615234), Vector2(54495.000000000,1056.767211914), Vector2(54787.000000000,1116.679077148),
	],
	&"rompiente_coral":[
		Vector2(5728.000000000,730.000000000), Vector2(6402.666503906,730.000000000), Vector2(7002.370605469,766.361938477),
		Vector2(7077.333496094,807.643859863), Vector2(7152.296386719,816.925842285), Vector2(7377.185058594,818.000000000),
		Vector2(7752.000000000,810.000000000),
	],
	&"tablas_de_la_marea":[
		Vector2(11228.000000000,800.000000000), Vector2(11520.571289062,774.000000000), Vector2(11886.286132812,730.000000000),
		Vector2(12252.000000000,730.000000000),
	],
	&"terrazas_del_descenso":[
		Vector2(11928.000000000,906.000000000), Vector2(12598.500000000,906.000000000), Vector2(12822.000000000,920.437011719),
	],
	&"valle_de_abanicos":[
		Vector2(15158.000000000,1170.000000000), Vector2(15231.916992188,1170.000000000), Vector2(15305.833007812,1082.000000000),
		Vector2(15601.500000000,1082.000000000), Vector2(15749.333007812,994.000000000), Vector2(15823.250000000,862.000000000),
		Vector2(15897.166992188,818.000000000), Vector2(16266.750000000,818.000000000), Vector2(16414.583984375,1038.000000000),
		Vector2(16562.416015625,1082.000000000), Vector2(16710.250000000,1082.000000000), Vector2(16932.000000000,1170.000000000),
	],
}

## Segundo estrato: auditoría de cápsula real y separación media física
## de ≥110 px con ≥4/7 cortes interiores, datos horneados en el probe.
const ALTERNATE_ROUTES := {
	&"arco_del_puerto":[
		Vector2(24108.000000000,1226.363525391), Vector2(24465.777343750,1199.836669922), Vector2(24752.000000000,1262.151855469),
	],
	&"boca_del_desfiladero":[
		Vector2(34978.000000000,740.000000000), Vector2(35272.000000000,740.000000000),
	],
	&"bodega_remanso":[
		Vector2(21958.000000000,740.000000000), Vector2(22624.000000000,740.000000000), Vector2(22772.000000000,740.000000000),
	],
	&"costillas_del_pecio":[
		Vector2(18368.000000000,740.000000000), Vector2(19042.742187500,740.000000000), Vector2(19717.486328125,740.000000000),
		Vector2(20392.228515625,740.000000000), Vector2(20992.000000000,740.000000000),
	],
	&"escalon_del_canon":[
		Vector2(26393.000000000,740.000000000), Vector2(26622.000000000,740.000000000),
	],
	&"gruta_del_sotavento":[
		Vector2(44123.000000000,740.000000000), Vector2(44784.820312500,740.000000000), Vector2(45446.644531250,740.000000000),
		Vector2(46108.464843750,740.000000000), Vector2(46182.000000000,740.000000000),
	],
	&"jardin_del_arco":[
		Vector2(20903.000000000,1049.408691406), Vector2(21573.695312500,1085.352661133), Vector2(21648.216796875,1126.000000000),
		Vector2(22020.826171875,1126.000000000), Vector2(22244.390625000,1068.494506836), Vector2(22617.000000000,1066.318725586),
	],
	&"jardin_orilla":[
		Vector2(27293.000000000,740.000000000), Vector2(27950.818359375,740.000000000), Vector2(28097.000000000,740.000000000),
	],
	&"muelles_escalonados":[
		Vector2(6478.000000000,1220.464599609), Vector2(6911.090820312,1162.201416016), Vector2(7272.000000000,1226.870239258),
	],
	&"paso_de_coral":[
		Vector2(18058.000000000,740.000000000), Vector2(18715.818359375,740.000000000), Vector2(18862.000000000,740.000000000),
	],
	&"repisa_del_faro":[
		Vector2(37193.000000000,740.000000000), Vector2(37607.000000000,740.000000000),
	],
	&"valle_de_abanicos":[
		Vector2(15158.000000000,740.000000000), Vector2(15823.250000000,740.000000000), Vector2(16488.500000000,740.000000000),
		Vector2(16932.000000000,740.000000000),
	],
}

## Horneado offline con la escena real (Godot 4.7.2), no se busca
## ruta en Android. 13 corredores principales y 11 alternativas cuya
## separación media supera 110 px y se comprobaron por cápsula real.
const V9_ROUTES := {
	&"bajio_de_los_abanicos":[
		Vector2(6598.000000000,818.000000000),
		Vector2(6671.200195312,818.000000000),
		Vector2(6817.600097656,950.000000000),
		Vector2(7037.200195312,950.000000000),
		Vector2(7183.600097656,1064.988037109),
		Vector2(7403.200195312,1083.706054688),
		Vector2(7842.399902344,1233.360473633),
		Vector2(8062.000000000,1233.360473633),
	],
	&"boca_inclinada_del_astillero":[
		Vector2(10328.000000000,1258.000000000),
		Vector2(10587.200195312,1383.100585938),
		Vector2(10652.000000000,1386.526489258),
	],
	&"cascada_de_burbujas":[
		Vector2(41943.000000000,1102.228881836),
		Vector2(42527.000000000,1038.114013672),
		Vector2(42819.000000000,1013.441772461),
		Vector2(43476.000000000,1103.085449219),
		Vector2(43622.000000000,994.000000000),
	],
	&"costillas_escalonadas_v9":[
		Vector2(18368.000000000,1174.000000000),
		Vector2(18735.500000000,1126.000000000),
		Vector2(18882.500000000,1038.000000000),
		Vector2(19103.000000000,1038.000000000),
		Vector2(19250.000000000,950.000000000),
		Vector2(19617.500000000,950.000000000),
		Vector2(19691.000000000,1082.000000000),
		Vector2(19838.000000000,1126.000000000),
		Vector2(20132.000000000,1126.000000000),
	],
	&"desfiladero_de_las_corrientes":[
		Vector2(23228.000000000,906.000000000),
		Vector2(23366.500000000,906.000000000),
		Vector2(23435.750000000,950.000000000),
		Vector2(23643.500000000,1309.892578125),
		Vector2(23782.000000000,1340.130004883),
	],
	&"escalones_de_la_escarpa":[
		Vector2(4478.000000000,1126.000000000),
		Vector2(4773.272949219,1126.000000000),
		Vector2(4847.090820312,1082.000000000),
		Vector2(5142.363769531,1082.000000000),
		Vector2(5216.181640625,994.000000000),
		Vector2(5511.454589844,994.000000000),
		Vector2(5659.090820312,1126.000000000),
		Vector2(6102.000000000,1126.000000000),
	],
	&"espolon_del_tiburon":[
		Vector2(22428.000000000,906.000000000),
		Vector2(22575.000000000,862.000000000),
		Vector2(22648.500000000,774.000000000),
		Vector2(22722.000000000,774.000000000),
	],
	&"jardin_orilla":[
		Vector2(27293.000000000,1043.622680664),
		Vector2(27658.455078125,1011.986206055),
		Vector2(27804.636718750,906.000000000),
		Vector2(28097.000000000,906.000000000),
	],
	&"poza_del_regreso":[
		Vector2(55603.000000000,1240.678588867),
		Vector2(55891.000000000,1281.466064453),
		Vector2(56107.000000000,1233.315917969),
	],
	&"remanente_del_oleaje":[
		Vector2(50288.000000000,1372.744262695),
		Vector2(50667.089843750,1385.301635742),
		Vector2(50818.726562500,1285.949340820),
		Vector2(50894.546875000,1170.000000000),
		Vector2(51122.000000000,1170.000000000),
	],
	&"remanso_de_la_cueva":[
		Vector2(47633.000000000,862.000000000),
		Vector2(47775.000000000,818.000000000),
		Vector2(47846.000000000,730.000000000),
		Vector2(47917.000000000,730.000000000),
	],
	&"rocas_de_la_bocana":[
		Vector2(40288.000000000,863.000000000),
		Vector2(40639.667968750,863.000000000),
		Vector2(40850.667968750,950.000000000),
		Vector2(41132.000000000,950.000000000),
	],
	&"salida_del_mirador":[
		Vector2(26768.000000000,867.793334961),
		Vector2(26913.599609375,862.000000000),
		Vector2(27059.199218750,1082.000000000),
		Vector2(27132.000000000,1126.000000000),
	],
}

const V9_ALTERNATES := {
	&"bajio_de_los_abanicos":[
		Vector2(6598.000000000,740.000000000),
		Vector2(7256.799804688,740.000000000),
		Vector2(7915.600097656,740.000000000),
		Vector2(8062.000000000,740.000000000),
	],
	&"boca_inclinada_del_astillero":[
		Vector2(10328.000000000,740.000000000),
		Vector2(10652.000000000,740.000000000),
	],
	&"cascada_de_burbujas":[
		Vector2(41943.000000000,740.000000000),
		Vector2(42016.000000000,740.000000000),
		Vector2(42089.000000000,804.000000000),
		Vector2(42162.000000000,818.000000000),
		Vector2(42381.000000000,818.000000000),
		Vector2(42527.000000000,772.000000000),
		Vector2(42673.000000000,772.000000000),
		Vector2(43257.000000000,740.000000000),
		Vector2(43622.000000000,740.000000000),
	],
	&"costillas_escalonadas_v9":[
		Vector2(18368.000000000,740.000000000),
		Vector2(19029.500000000,740.000000000),
		Vector2(19691.000000000,740.000000000),
		Vector2(20132.000000000,740.000000000),
	],
	&"desfiladero_de_las_corrientes":[
		Vector2(23228.000000000,740.000000000),
		Vector2(23782.000000000,740.000000000),
	],
	&"escalones_de_la_escarpa":[
		Vector2(4478.000000000,740.000000000),
		Vector2(5142.363769531,740.000000000),
		Vector2(5806.727050781,740.000000000),
		Vector2(6102.000000000,740.000000000),
	],
	&"jardin_orilla":[
		Vector2(27293.000000000,740.000000000),
		Vector2(27950.818359375,740.000000000),
		Vector2(28097.000000000,740.000000000),
	],
	&"poza_del_regreso":[
		Vector2(55603.000000000,788.000000000),
		Vector2(56107.000000000,788.000000000),
	],
	&"remanente_del_oleaje":[
		Vector2(50288.000000000,740.000000000),
		Vector2(50894.546875000,740.000000000),
		Vector2(51122.000000000,740.000000000),
	],
	&"rocas_de_la_bocana":[
		Vector2(40288.000000000,740.000000000),
		Vector2(40921.000000000,740.000000000),
		Vector2(41132.000000000,740.000000000),
	],
	&"salida_del_mirador":[
		Vector2(26768.000000000,862.000000000),
		Vector2(26840.800781250,862.000000000),
		Vector2(26986.400390625,740.000000000),
		Vector2(27132.000000000,740.000000000),
	],
}


static func plan(stage: CoralStage) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var phase := stage.DEFINITION.level_number
	if stage.DEFINITION.world_id != "world_02" or not phase in [1,2,3]:
		return result
	var bed := CoralWater.BEACH_BED + stage._sea_offset
	var obstacles := _obstacles(stage)
	var navigation := _navigation_obstacles(stage)
	var records: Array = PLOTS[phase - 1].duplicate()
	if stage.has_meta(&"coral_v9_dive_spans"):
		records.append_array(V9_PLOTS[phase - 1])
	for record in records:
		var start := _project(stage,float(record[3]))
		var end := _project(stage,float(record[4]))
		var span := Vector2(start,end)
		if end-start < 280.0 or not _span_available(stage,span,phase):
			continue
		if result.any(func(previous:Dictionary)->bool:return previous.span.x < span.y and previous.span.y > span.x):
			continue
		var floor := _profile(span,bed,record[5],obstacles)
		var solids: Array[Dictionary] = []
		for desc in record[6]:
			var solid := _platform(desc,span,floor,obstacles)
			if not solid.is_empty():
				solids.append(solid)
		# La cota de pies del camino debe quedar dentro del espacio libre
		# real. Los apoyos emergidos se cruzan por encima o nadando abajo.
		var points: Array[Vector2] = []
		for fraction in [.18,.47,.79]:
			var x := lerpf(start,end,fraction)
			var y := _height_at(floor,x)-104.0
			if record[2] == &"surf" or record[2] == &"docks":
				y=CoralWater.BEACH_SURFACE+108.0
			if record[2] == &"arch" and fraction<.5:
				y=minf(y,CoralWater.BEACH_SURFACE+245.0)
			y=_clear_lane(Vector2(x,y),floor,solids,navigation)
			points.append(Vector2(x,y))
		var v9:=stage.has_meta(&"coral_v9_dive_spans")
		var baked_route:=_baked_route(record[0],span,false,v9)
		var intent:=points.duplicate()
		# La cápsula real del ensayo detectó un apoyo antiguo junto al
		# punto medio previsto de la bodega. Su corredor ya comprobado
		# pasa por encima de esa repisa; usar precisamente ese punto lane,
		# no mover el suelo/plataforma ni la trayectoria horneada.
		if record[0]==&"bodega_remanso" and baked_route.size()>3:
			points[1]=baked_route[3]
		var plot := {"id":record[0],"chapter":record[1],"phase":phase,"kind":record[2],
			"span":span,"floor":floor,"solids":solids,"lane":points[1],"points":points,
			"route_points":baked_route,"route_intent":intent,
			"alternate_route_points":_baked_route(record[0],span,true,v9)}
		if not record[7].is_empty():
			var fx := lerpf(start,end,float(record[7][0]))
			var fy := _height_at(floor,fx)
			plot["flow"]={"at":Vector2(fx,fy-12.0),"push":Vector2(record[7][1],record[7][2]),
				"span":Vector2(fx-95.0,fx+95.0),"wake":Vector2(fx+140.0,fy-148.0)}
		result.append(plot)
	return result


static func _baked_route(id: StringName, span: Vector2, alternate:=false,v9:=false) -> Array[Vector2]:
	var route: Array[Vector2]=[]
	var catalog: Dictionary=ALTERNATE_ROUTES if alternate else ROUTES
	if v9:
		catalog=V9_ALTERNATES if alternate else V9_ROUTES
	route.assign(catalog.get(id,[]))
	# Una compactación nueva obliga a regenerar los datos de auditoría,
	# nunca a buscar caminos en el móvil. La geometría sí permanece libre.
	if route.size()<2 or absf(route[0].x-(span.x+48.0))>0.1 \
			or absf(route[-1].x-(span.y-48.0))>0.1:
		return []
	return route


static func _project(stage: CoralStage, value: float) -> float:
	return stage.route_pacing.project(value) if stage.route_pacing != null else value


static func _span_available(stage: CoralStage, span: Vector2, phase: int) -> bool:
	# Los primeros/últimos 448px de cada mar son la playa de autoría: el
	# perfil de relieve no pisa sus normales ni vuelve a crear pared.
	var inside := false
	for ocean: Vector2 in stage._ocean_spans:
		if span.x >= ocean.x + CoralWater.BEACH_WET_RUNOUT and span.y <= ocean.y - CoralWater.BEACH_WET_RUNOUT:
			inside=true
			break
	if not inside:
		return false
	for trench: Vector2 in stage._trenches:
		if trench.x - 26.0 < span.y and trench.y + 26.0 > span.x:
			return false
	# En la primera fase el x permanece sin compactar hasta la bifurcación;
	# las otras dos referencias también preceden a la banda omitida.
	var fork: Vector2=FORKS[phase-1]
	if span.x < fork.y+90.0 and span.y > fork.x-90.0:
		return false
	for key: Vector2 in stage.DEFINITION.key_positions:
		if span.x<key.x+105.0 and span.y>key.x-105.0:
			return false
	return true


static func _obstacles(stage: CoralStage) -> Array[Rect2]:
	var obstacles: Array[Rect2]=[]
	for p: Rect2 in stage.DEFINITION.raised_platforms + stage.DEFINITION.recovery_platforms:
		obstacles.append(p.grow_individual(28,12,28,104))
	for track in stage.DEFINITION.moving_platforms:
		var low: Vector2=track.start_position.min(track.end_position)
		var high: Vector2=track.start_position.max(track.end_position)
		obstacles.append(Rect2(low-Vector2(track.width*.5+36,90),high-low+Vector2(track.width+72,196)))
	for at: Vector3 in stage.DEFINITION.object_spawns:
		obstacles.append(Rect2(Vector2(at.x-88,at.y-42),Vector2(176,110)))
	for at: Vector2 in stage.DEFINITION.key_positions:
		obstacles.append(Rect2(at-Vector2(125,80),Vector2(250,160)))
	for at: Vector2 in stage.DEFINITION.crystal_positions:
		var point := stage.ocean_point(at)
		obstacles.append(Rect2(point-Vector2(68,45),Vector2(136,104)))
	for at: Vector2 in stage.DEFINITION.fragment_positions:
		obstacles.append(Rect2(at-Vector2(70,48),Vector2(140,106)))
	# La guía no toca el ID de conchas normales. El colocador de premios
	# definitivo puede acomodar las conchas sobre el nuevo perfil,
	# conservando las ya registradas y las especiales.
	return obstacles


static func _navigation_obstacles(stage: CoralStage) -> Array[Rect2]:
	# A diferencia de las reservas de terreno, aquí sólo importa la
	# colisión del cuerpo completo. Una concha, llave o ficha no es pared.
	var result: Array[Rect2]=[]
	for p: Rect2 in stage.DEFINITION.raised_platforms + stage.DEFINITION.recovery_platforms:
		result.append(p.grow(3.0))
	for track in stage.DEFINITION.moving_platforms:
		var low: Vector2=track.start_position.min(track.end_position)
		var high: Vector2=track.start_position.max(track.end_position)
		result.append(Rect2(low-Vector2(track.width*.5+4.0,12.0),
			high-low+Vector2(track.width+8.0,64.0)))
	return result


static func _profile(span: Vector2, bed: float, knots: Array, obstacles: Array[Rect2]) -> PackedVector2Array:
	var profile := PackedVector2Array()
	var steps := maxi(16,ceili((span.y-span.x)/25.0))
	for i in range(steps+1):
		var t:=float(i)/steps
		var x:=lerpf(span.x,span.y,t)
		var displacement:=0.0
		for j in range(1,knots.size()):
			if t<=float(knots[j][0])+0.00001:
				var mixer:=smoothstep(float(knots[j-1][0]),float(knots[j][0]),t)
				displacement=lerpf(float(knots[j-1][1]),float(knots[j][1]),mixer)
				break
		# Abrir espacio bajo una plataforma nunca puede elevar el nuevo
		# fondo sobre su borde inferior ni enterrar un objeto protegido.
		var y:=bed+displacement
		for rect: Rect2 in obstacles:
			if x>=rect.position.x and x<=rect.end.x:
				y=maxf(y,minf(bed,rect.end.y))
		var edge:=minf(x-span.x,span.y-x)
		y=clampf(y,bed-edge*1.35,bed+minf(158.0,edge*1.35))
		profile.append(Vector2(x,y))
	# Suavizar sólo físicamente los picos que el recorte de una reserva
	# haya elevado. No reintroducir una intersección ni subir un apoyo.
	for i in range(1,profile.size()):
		var p:=profile[i]
		p.y=maxf(p.y,profile[i-1].y-(p.x-profile[i-1].x)*1.30)
		profile[i]=p
	for i in range(profile.size()-2,-1,-1):
		var p:=profile[i]
		p.y=maxf(p.y,profile[i+1].y-(profile[i+1].x-p.x)*1.30)
		profile[i]=p
	profile[0]=Vector2(span.x,bed)
	profile[profile.size()-1]=Vector2(span.y,bed)
	return profile


static func _platform(desc: Array, span: Vector2, floor: PackedVector2Array, obstacles: Array[Rect2]) -> Dictionary:
	var x:=lerpf(span.x,span.y,float(desc[0]))
	var y:=float(desc[1])
	var w:=float(desc[2])
	var material: StringName=desc[3]
	var slope:=float(desc[4])
	var height:=48.0 if material==&"wood" else 83.0
	var left:=x-w*.5
	var right:=x+w*.5
	if left<span.x+20.0 or right>span.y-20.0:
		return {}
	# Borde superior biselado y apoyo continuo; intradós erosionado,
	# no una caja. Las uniones del arte usan estos mismos puntos.
	var polygon:=PackedVector2Array([
		Vector2(left,y+12.0),Vector2(left+18.0,y+3.0),
		Vector2(x-w*.18,y+slope*.32),Vector2(x+w*.16,y+slope*.67),
		Vector2(right-21.0,y+slope),Vector2(right,y+slope+13.0),
		Vector2(right-14.0,y+slope+height*.70),Vector2(x+w*.27,y+height),
		Vector2(x-w*.03,y+height+11.0),Vector2(left+30.0,y+height*.80)])
	var bounds:=_bounds(polygon)
	for rect in obstacles:
		if bounds.grow(18).intersects(rect):
			return {}
	# Apertura inferior suficiente para nadar por debajo de verdad.
	for fraction in [0.0,.25,.5,.75,1.0]:
		if bounds.end.y+152.0>_height_at(floor,lerpf(left,right,fraction)):
			return {}
	return {"polygon":polygon,"material":material,"support":&"float" if material==&"wood" and y<=620 else &"rear_arch",
		"top":PackedVector2Array(polygon.slice(0,6))}


static func _bounds(points: PackedVector2Array) -> Rect2:
	var box:=Rect2(points[0],Vector2.ZERO)
	for point in points:
		box=box.expand(point)
	return box


static func _height_at(floor: PackedVector2Array, x: float) -> float:
	var lo:=0
	var hi:=floor.size()-1
	if x<=floor[lo].x:
		return floor[lo].y
	if x>=floor[hi].x:
		return floor[hi].y
	while hi-lo>1:
		var mid:=int((lo+hi)/2.0)
		if floor[mid].x>x:
			hi=mid
		else:
			lo=mid
	return lerpf(floor[lo].y,floor[hi].y,inverse_lerp(floor[lo].x,floor[hi].x,x))


static func _clear_lane(point: Vector2, floor: PackedVector2Array, solids: Array[Dictionary], obstacles: Array[Rect2]) -> float:
	var bottom:=INF
	for offset: float in [-28,0,28]:
		bottom=minf(bottom,_height_at(floor,point.x+offset)-9.0)
	var rects: Array[Rect2]=obstacles.duplicate()
	for solid in solids:
		rects.append(_bounds(solid.polygon).grow(4.0))
	var desired:=clampf(point.y,CoralWater.BEACH_SURFACE+98.0,bottom)
	# Comprobar la cápsula conservadora contra TODAS las reservas a la vez;
	# una resolución rectángulo a rectángulo podría reintroducir la primera
	# colisión al saltar encima de otra. No bloquear al jugador por mirar ID.
	for distance in range(0,901,14):
		for sign_value: float in ([1.0] if distance==0 else [-1.0,1.0]):
			var y:=desired+float(distance)*sign_value
			if y<CoralWater.BEACH_SURFACE+98.0 or y>bottom:
				continue
			var body:=Rect2(Vector2(point.x-27.0,y-88.0),Vector2(54.0,87.0))
			if not rects.any(func(rect: Rect2):return rect.intersects(body)):
				return y
	return desired


static func _route_points(span: Vector2, authored: Array[Vector2], floor: PackedVector2Array,
		solids: Array[Dictionary], obstacles: Array[Rect2]) -> Array[Vector2]:
	# Datos de auditoría, no un piloto ni marcadores adicionales. Se
	# conserva la intención de autoría (cambiar de profundidad en cada
	# parcela) pero se insertan rodeos alrededor de las plataformas y los
	# recorridos barridos antiguos. Una cuadrícula local se evalúa una
	# sola vez en el probe offline; el juego usa ROUTES, no esta función.
	var rects: Array[Rect2]=[]
	for p: Rect2 in obstacles:
		if p.position.x<span.y+40.0 and p.end.x>span.x-40.0:
			rects.append(p)
	for solid in solids:
		rects.append(_bounds(solid.polygon).grow(4.0))
	var columns:=maxi(3,ceili((span.y-span.x-96.0)/76.0))
	var states: Dictionary={}
	for column in range(columns+1):
		var x:=lerpf(span.x+48.0,span.y-48.0,float(column)/columns)
		var desire:=_authored_y(authored,x)
		var floor_y:=_height_at(floor,x)
		var candidates: Array[float]=[]
		for offset: float in [0,-32,32,-64,64]:
			var sample:=clampf(desire+offset,CoralWater.BEACH_SURFACE+112.0,floor_y-32.0)
			if not candidates.has(sample):
				candidates.append(sample)
		var y:=CoralWater.BEACH_SURFACE+112.0
		while y<=floor_y-32.0:
			if not candidates.has(y):
				candidates.append(y)
			y+=44.0
		var next: Dictionary={}
		for row: float in candidates:
			var at:=Vector2(x,row)
			if not _route_clear(at,floor,rects):
				continue
			var deviation:=absf(row-desire)*0.41
			if column==0:
				next[row]={"cost":deviation,"path":[at]}
				continue
			var best_cost:=INF
			var best_path: Array=[]
			for previous in states:
				if absf(float(previous)-row)>166.0:
					continue
				var predecessor: Dictionary=states[previous]
				var trace: Array=predecessor.path
				var last: Vector2=trace[-1]
				var cost:=float(predecessor.cost)+last.distance_to(at)+deviation
				if cost>=best_cost or not _route_segment_clear(last,at,floor,rects):
					continue
				best_cost=cost
				best_path=trace
			if not best_path.is_empty():
				var path:=best_path.duplicate()
				path.append(at)
				next[row]={"cost":best_cost,"path":path}
		states=next
		if states.is_empty():
			return []
	var best: Array=[]
	var cost:=INF
	for state: Dictionary in states.values():
		if float(state.cost)<cost:
			cost=float(state.cost)
			best=state.path
	if best.size()<2:
		return []
	# La simplificación conserva los cambios de profundidad y deja
	# margen frente a las esquinas. Los puntos resultantes son pies,
	# no centros del sprite.
	var route: Array[Vector2]=[best[0]]
	var index:=0
	while index<best.size()-1:
		var until:=index+1
		for candidate in range(index+2,best.size()):
			var from: Vector2=best[index]
			var to: Vector2=best[candidate]
			if to.x-from.x>680.0 or not _route_segment_clear(from,to,floor,rects):
				break
			var deviation:=0.0
			for i in range(index+1,candidate):
				deviation=maxf(deviation,Vector2(best[i]).distance_to(Geometry2D.get_closest_point_to_segment(best[i],from,to)))
			if deviation>28.0:
				break
			until=candidate
		route.append(best[until])
		index=until
	return route


static func _authored_y(points: Array[Vector2], x: float) -> float:
	for i in range(1,points.size()):
		if x<=points[i].x:
			return lerpf(points[i-1].y,points[i].y,clampf(inverse_lerp(points[i-1].x,points[i].x,x),0.0,1.0))
	return points[-1].y


static func _route_clear(point: Vector2, floor: PackedVector2Array, rects: Array[Rect2]) -> bool:
	# La caja más grande que la cápsula incluye margen para frenar y
	# corregir. La prueba posterior mueve a Diego real, no esta caja.
	if point.y<CoralWater.BEACH_SURFACE+106.0:
		return false
	for offset: float in [-33,0,33]:
		if point.y+12.0>_height_at(floor,point.x+offset):
			return false
	var body:=Rect2(Vector2(point.x-33.0,point.y-103.0),Vector2(66.0,115.0))
	return not rects.any(func(rect: Rect2):return rect.intersects(body))


static func _route_segment_clear(a: Vector2,b: Vector2,floor: PackedVector2Array,rects: Array[Rect2]) -> bool:
	var steps:=maxi(2,ceili(a.distance_to(b)/24.0))
	for i in range(steps+1):
		if not _route_clear(a.lerp(b,float(i)/steps),floor,rects):
			return false
	return true
