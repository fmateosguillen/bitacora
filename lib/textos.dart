/// Textos de la app en las lenguas cooficiales.
///
/// La clave es el texto en castellano, tal como aparece en el código. Si una
/// frase no está aquí, se muestra en castellano. Las noticias, leyes y
/// promesas (los datos) siguen en castellano.
library;

/// Idiomas disponibles, en el orden del selector de Ajustes.
const idiomas = <String, String>{
  'es': 'Castellano',
  'ca': 'Català / Valencià',
  'gl': 'Galego',
  'eu': 'Euskara',
};

String _idioma = 'es';
String get idiomaActual => _idioma;
set idiomaActual(String v) => _idioma = idiomas.containsKey(v) ? v : 'es';

/// Traduce un texto. En los huecos {n}, {x}… pone los valores de [v].
String tr(String es, [Map<String, Object> v = const {}]) {
  var s = es;
  if (_idioma != 'es') {
    final t = _textos[es];
    if (t != null) s = t[const ['ca', 'gl', 'eu'].indexOf(_idioma)];
  }
  v.forEach((k, x) => s = s.replaceAll('{$k}', '$x'));
  return s;
}

/// es: [ca, gl, eu]
const _textos = <String, List<String>>{
  // Navegación
  'Partidos': ['Partits', 'Partidos', 'Alderdiak'],
  'El diario de a bordo de la política española': [
    'El diari de bord de la política espanyola',
    'O diario de a bordo da política española',
    'Espainiako politikaren itsas egunkaria',
  ],
  'Hoy': ['Avui', 'Hoxe', 'Gaur'],
  'Leyes': ['Lleis', 'Leis', 'Legeak'],
  'Rumbo': ['Rumb', 'Rumbo', 'Norabidea'],
  'Ajustes': ['Configuració', 'Axustes', 'Ezarpenak'],

  // Ajustes
  'Idioma': ['Idioma', 'Idioma', 'Hizkuntza'],
  'Las noticias siguen en castellano por ahora.': [
    'Les notícies continuen en castellà de moment.',
    'As noticias seguen en castelán polo de agora.',
    'Albisteak gaztelaniaz daude oraingoz.',
  ],
  'Tamaño de letra': ['Mida de la lletra', 'Tamaño da letra', 'Letra-tamaina'],
  'Apariencia': ['Aparença', 'Aparencia', 'Itxura'],
  'Auto': ['Auto', 'Auto', 'Auto'],
  'Día': ['Dia', 'Día', 'Eguna'],
  'Noche': ['Nit', 'Noite', 'Gaua'],
  'Tu zona': ['La teva zona', 'A túa zona', 'Zure eremua'],
  'Lo que afecta a todo el país te llega siempre. Elige además las '
          'provincias o comunidades que te interesan.':
      [
        "El que afecta tot el país t'arriba sempre. Tria, a més, les "
            "províncies o comunitats que t'interessen.",
        'O que afecta a todo o país chégache sempre. Escolle ademais as '
            'provincias ou comunidades que che interesan.',
        'Herrialde osoari eragiten diona beti iritsiko zaizu. Aukeratu, '
            'gainera, interesatzen zaizkizun probintziak edo erkidegoak.',
      ],
  'Todo el país': ['Tot el país', 'Todo o país', 'Herrialde osoa'],
  'Una provincia, varias o todo el país': [
    'Una província, diverses o tot el país',
    'Unha provincia, varias ou todo o país',
    'Probintzia bat, batzuk edo herrialde osoa',
  ],
  'Partidos que sigues': [
    'Partits que segueixes',
    'Partidos que segues',
    'Jarraitzen dituzun alderdiak',
  ],
  'Recibirás avisos de lo que les afecte. Puedes no elegir ninguno.': [
    "Rebràs avisos del que els afecti. Pots no triar-ne cap.",
    'Recibirás avisos do que lles afecte. Podes non escoller ningún.',
    'Haiei eragiten dienaren abisuak jasoko dituzu. Bat ere ez aukera '
        'dezakezu.',
  ],
  'Ver los {n} partidos': [
    'Veure els {n} partits',
    'Ver os {n} partidos',
    'Ikusi {n} alderdiak',
  ],
  'Avisos': ['Avisos', 'Avisos', 'Abisuak'],
  'Las notificaciones llegarán en una próxima versión. Tus preferencias '
          'ya quedan guardadas.':
      [
        'Les notificacions arribaran en una propera versió. Les teves '
            'preferències ja queden desades.',
        'As notificacións chegarán nunha próxima versión. As túas '
            'preferencias xa quedan gardadas.',
        'Jakinarazpenak hurrengo bertsio batean iritsiko dira. Zure '
            'hobespenak gordeta geratzen dira.',
      ],
  'Sobre Bitácora': ['Sobre Bitácora', 'Sobre Bitácora', 'Bitácorari buruz'],
  'Cómo verificamos la información': [
    'Com verifiquem la informació',
    'Como verificamos a información',
    'Nola egiaztatzen dugun informazioa',
  ],
  'Ver la guía de la app': [
    "Veure la guia de l'app",
    'Ver a guía da app',
    'Ikusi aplikazioaren gida',
  ],
  'Reportar un fallo': ['Informar d\'un error', 'Informar dun erro', 'Akats baten berri eman'],
  'Un dato mal, algo que falta o la app falla': [
    "Una dada malament, alguna cosa que falta o l'app falla",
    'Un dato mal, algo que falta ou a app falla',
    'Datu oker bat, zerbait falta da edo aplikazioak huts egiten du',
  ],
  'Código abierto': ['Codi obert', 'Código aberto', 'Kode irekia'],
  'Buscar novedades': ['Cercar novetats', 'Buscar novidades', 'Bilatu berritasunak'],
  'Datos al día': ['Dades al dia', 'Datos ao día', 'Datuak eguneratuta'],
  'Sin conexión. Mostramos lo último guardado.': [
    "Sense connexió. Mostrem l'últim que s'ha desat.",
    'Sen conexión. Amosamos o último gardado.',
    'Konexiorik ez. Gordetako azkena erakusten dugu.',
  ],
  'Cómo verificamos': ['Com verifiquem', 'Como verificamos', 'Nola egiaztatzen dugun'],
  'La regla de oro': ["La regla d'or", 'A regra de ouro', 'Urrezko araua'],
  'Un hecho entra en Bitácora solo si lo respalda un documento oficial '
          '(BOE, Congreso, Senado, Moncloa, Ministerio del Interior, Casa '
          'Real) o si lo confirman al menos tres medios de líneas editoriales '
          'distintas y el propio protagonista.':
      [
        "Un fet entra a Bitácora només si el recolza un document oficial "
            "(BOE, Congrés, Senat, Moncloa, Ministeri de l'Interior, Casa "
            "Reial) o si el confirmen almenys tres mitjans de línies "
            "editorials diferents i el mateix protagonista.",
        'Un feito entra en Bitácora só se o respalda un documento oficial '
            '(BOE, Congreso, Senado, Moncloa, Ministerio do Interior, Casa '
            'Real) ou se o confirman polo menos tres medios de liñas '
            'editoriais distintas e o propio protagonista.',
        'Gertaera bat Bitácoran sartzen da agiri ofizial batek babesten '
            'badu soilik (BOE, Kongresua, Senatua, Moncloa, Barne '
            'Ministerioa, Errege Etxea), edo ildo editorial desberdineko '
            'hiru hedabidek gutxienez eta protagonistak berak baieztatzen '
            'badute.',
      ],
  'Los rumores, las fuentes anónimas y las encuestas nunca entran.': [
    'Els rumors, les fonts anònimes i les enquestes no hi entren mai.',
    'Os rumores, as fontes anónimas e as enquisas nunca entran.',
    'Zurrumurruak, iturri anonimoak eta inkestak ez dira inoiz sartzen.',
  ],
  'Los sellos': ['Els segells', 'Os selos', 'Zigiluak'],
  'El dato sale de un documento oficial, que enlazamos.': [
    "La dada surt d'un document oficial, que enllacem.",
    'O dato sae dun documento oficial, que ligamos.',
    'Datua agiri ofizial batetik dator, eta esteka jartzen dugu.',
  ],
  'El dato está confirmado por varios medios. En cuanto se publique el '
          'documento oficial, lo cambiamos por ese.':
      [
        "La dada està confirmada per diversos mitjans. Quan es publiqui el "
            "document oficial, la canviarem per aquest.",
        'O dato está confirmado por varios medios. En canto se publique o '
            'documento oficial, cambiámolo por ese.',
        'Datua hainbat hedabidek baieztatu dute. Agiri ofiziala '
            'argitaratzen denean, harekin ordezkatuko dugu.',
      ],
  'Neutralidad': ['Neutralitat', 'Neutralidade', 'Neutraltasuna'],
  'Todos los partidos tienen el mismo espacio, la misma plantilla y el '
          'mismo tamaño. Los ordenamos por número de escaños.':
      [
        "Tots els partits tenen el mateix espai, la mateixa plantilla i la "
            "mateixa mida. Els ordenem per nombre d'escons.",
        'Todos os partidos teñen o mesmo espazo, o mesmo modelo e o mesmo '
            'tamaño. Ordenámolos por número de escanos.',
        'Alderdi guztiek leku, txantiloi eta tamaina bera dute. Eserleku '
            'kopuruaren arabera ordenatzen ditugu.',
      ],
  'No opinamos si algo es bueno o malo. Explicamos qué hace y qué dicen '
          'quienes lo defienden y quienes lo critican, con sus propias '
          'palabras.':
      [
        "No opinem si una cosa és bona o dolenta. Expliquem què fa i què "
            "diuen els qui la defensen i els qui la critiquen, amb les seves "
            "pròpies paraules.",
        'Non opinamos se algo é bo ou malo. Explicamos que fai e que din '
            'quen o defende e quen o critica, coas súas propias palabras.',
        'Ez dugu esaten zerbait ona ala txarra den. Zer egiten duen '
            'azaltzen dugu, eta zer dioten defendatzen eta kritikatzen '
            'dutenek, beren hitzekin.',
      ],
  'Contrastamos con prensa de distintas líneas: El País, elDiario.es, '
          'Público, El Confidencial, La Vanguardia, 20minutos, El Mundo, ABC, '
          'La Razón y El Español, además de las agencias EFE y Europa Press.':
      [
        "Contrastem amb premsa de línies diferents: El País, elDiario.es, "
            "Público, El Confidencial, La Vanguardia, 20minutos, El Mundo, "
            "ABC, La Razón i El Español, a més de les agències EFE i Europa "
            "Press.",
        'Contrastamos con prensa de distintas liñas: El País, elDiario.es, '
            'Público, El Confidencial, La Vanguardia, 20minutos, El Mundo, '
            'ABC, La Razón e El Español, ademais das axencias EFE e Europa '
            'Press.',
        'Ildo desberdineko prentsarekin egiaztatzen dugu: El País, '
            'elDiario.es, Público, El Confidencial, La Vanguardia, '
            '20minutos, El Mundo, ABC, La Razón eta El Español, eta EFE eta '
            'Europa Press agentziekin.',
      ],
  'Errores': ['Errors', 'Erros', 'Akatsak'],
  'Si nos equivocamos, lo corregimos y lo dejamos anotado con la fecha y '
          'el motivo. Todo el historial de cambios es público en GitHub.':
      [
        "Si ens equivoquem, ho corregim i ho deixem anotat amb la data i el "
            "motiu. Tot l'historial de canvis és públic a GitHub.",
        'Se nos equivocamos, corrixímolo e deixámolo anotado coa data e o '
            'motivo. Todo o historial de cambios é público en GitHub.',
        'Oker bagaude, zuzendu egiten dugu eta data eta arrazoia idatzita '
            'uzten ditugu. Aldaketen historia osoa publikoa da GitHuben.',
      ],
  '¿Has visto un dato mal, algo que falta o un fallo de la app? '
          'Cuéntanoslo y lo revisamos.':
      [
        "Has vist una dada malament, alguna cosa que falta o un error de "
            "l'app? Explica-ho i ho revisarem.",
        'Viches un dato mal, algo que falta ou un erro da app? Cóntanolo e '
            'revisámolo.',
        'Datu oker bat, falta den zerbait edo aplikazioaren akats bat ikusi '
            'duzu? Kontaiguzu eta berrikusiko dugu.',
      ],
  'Bitácora es de código abierto: todo lo que hace la app, y todos los '
          'datos que muestra, se pueden leer, revisar y copiar libremente. Así '
          'cualquiera puede comprobar que no escondemos nada.':
      [
        "Bitácora és de codi obert: tot el que fa l'app, i totes les dades "
            "que mostra, es poden llegir, revisar i copiar lliurement. Així "
            "qualsevol pot comprovar que no amaguem res.",
        'Bitácora é de código aberto: todo o que fai a app, e todos os datos '
            'que amosa, pódense ler, revisar e copiar libremente. Así '
            'calquera pode comprobar que non agochamos nada.',
        'Bitácora kode irekikoa da: aplikazioak egiten duen guztia, eta '
            'erakusten dituen datu guztiak, libreki irakurri, berrikusi eta '
            'kopiatu daitezke. Horrela edonork egiazta dezake ez dugula '
            'ezer ezkutatzen.',
      ],
  'Ver el código en GitHub': [
    'Veure el codi a GitHub',
    'Ver o código en GitHub',
    'Ikusi kodea GitHuben',
  ],

  // Bienvenida
  'Cada día, lo que ha pasado en política explicado en español normal.': [
    'Cada dia, el que ha passat en política explicat amb paraules senzilles.',
    'Cada día, o que pasou en política explicado con palabras sinxelas.',
    'Egunero, politikan gertatutakoa hitz errazekin azalduta.',
  ],
  'Solo hechos oficiales o confirmados por varios medios. Nada de rumores.': [
    'Només fets oficials o confirmats per diversos mitjans. Res de rumors.',
    'Só feitos oficiais ou confirmados por varios medios. Nada de rumores.',
    'Gertaera ofizialak edo hainbat hedabidek baieztatuak soilik. '
        'Zurrumururik ez.',
  ],
  'Todos los partidos por igual. No opinamos: explicamos.': [
    'Tots els partits per igual. No opinem: expliquem.',
    'Todos os partidos por igual. Non opinamos: explicamos.',
    'Alderdi guztiak berdin. Ez dugu iritzirik ematen: azaldu egiten dugu.',
  ],
  'Siempre con fuentes, para que puedas comprobarlo tú.': [
    'Sempre amb fonts, perquè ho puguis comprovar tu.',
    'Sempre con fontes, para que poidas comprobalo ti.',
    'Beti iturriekin, zuk zeuk egiaztatu ahal izateko.',
  ],
  '¿Quieres seguir a algún partido?': [
    'Vols seguir algun partit?',
    'Queres seguir algún partido?',
    'Alderdiren bati jarraitu nahi diozu?',
  ],
  'Es opcional y puedes cambiarlo cuando quieras en Ajustes.': [
    'És opcional i ho pots canviar quan vulguis a Configuració.',
    'É opcional e podes cambialo cando queiras en Axustes.',
    'Aukerakoa da, eta nahi duzunean alda dezakezu Ezarpenetan.',
  ],
  'Ver los {n} partidos, también los que no tienen escaño': [
    "Veure els {n} partits, també els que no tenen escó",
    'Ver os {n} partidos, tamén os que non teñen escano',
    'Ikusi {n} alderdiak, eserlekurik ez dutenak ere bai',
  ],
  'Empezar': ['Començar', 'Comezar', 'Hasi'],

  // Tutorial
  'Saltar': ['Ometre', 'Saltar', 'Saltatu'],
  'Siguiente': ['Següent', 'Seguinte', 'Hurrengoa'],
  'Paso {n} de {t}': ['Pas {n} de {t}', 'Paso {n} de {t}', '{n}. urratsa {t}tik'],
  'Cada mañana, lo importante de la política en pocas tarjetas. Toca una '
          'para leer «¿Qué significa?»: a quién afecta y cómo, en tu día a día.':
      [
        "Cada matí, el més important de la política en poques targetes. "
            "Toca'n una per llegir «Què vol dir?»: a qui afecta i com, en el "
            "teu dia a dia.",
        'Cada mañá, o importante da política en poucas tarxetas. Toca unha '
            'para ler «Que significa?»: a quen afecta e como, no teu día a '
            'día.',
        'Goizero, politikako garrantzitsuena txartel gutxitan. Ukitu bat '
            '«Zer esan nahi du?» irakurtzeko: nori eta nola eragiten dion, '
            'zure egunerokoan.',
      ],
  'Cada noticia lleva un sello. «Oficial» si sale de un documento oficial, '
          'como el BOE. «Contrastado» si lo confirman varios medios de líneas '
          'distintas y el propio protagonista. Nada de rumores.':
      [
        "Cada notícia porta un segell. «Oficial» si surt d'un document "
            "oficial, com el BOE. «Contrastat» si ho confirmen diversos "
            "mitjans de línies diferents i el mateix protagonista. Res de "
            "rumors.",
        'Cada noticia leva un selo. «Oficial» se sae dun documento oficial, '
            'como o BOE. «Contrastado» se o confirman varios medios de liñas '
            'distintas e o propio protagonista. Nada de rumores.',
        'Albiste bakoitzak zigilu bat du. «Ofiziala», agiri ofizial batetik '
            'badator, BOEtik adibidez. «Egiaztatua», ildo desberdineko '
            'hainbat hedabidek eta protagonistak berak baieztatzen badute. '
            'Zurrumururik ez.',
      ],
  'La cabecera': ['La capçalera', 'A cabeceira', 'Goiburua'],
  'Arriba ves quién gobierna y en qué paso estamos: recuento, Cortes, '
          'investidura… Tócala para ver qué significa cada paso.':
      [
        "A dalt veus qui governa i en quin pas som: recompte, Corts, "
            "investidura… Toca-la per veure què vol dir cada pas.",
        'Arriba ves quen goberna e en que paso estamos: reconto, Cortes, '
            'investidura… Tócaa para ver que significa cada paso.',
        'Goian ikusten duzu nork gobernatzen duen eta zein urratsetan gauden: '
            'zenbaketa, Gorteak, inbestidura… Ukitu urrats bakoitzak zer esan '
            'nahi duen ikusteko.',
      ],
  'Bitácora': ['Bitácora', 'Bitácora', 'Bitácora'],
  'Todo lo ocurrido, día a día. Busca como lo dirías: «vivienda en '
          'Sevilla», «qué pasó con el PSOE» o «leyes con Rajoy». También hay '
          'filtros por tema, partido, zona y fechas.':
      [
        "Tot el que ha passat, dia a dia. Cerca com ho diries: «habitatge a "
            "Sevilla», «què va passar amb el PSOE» o «lleis amb Rajoy». També "
            "hi ha filtres per tema, partit, zona i dates.",
        'Todo o ocorrido, día a día. Busca como o dirías: «vivenda en '
            'Sevilla», «que pasou co PSOE» ou «leis con Rajoy». Tamén hai '
            'filtros por tema, partido, zona e datas.',
        'Gertatutako guztia, egunez egun. Bilatu esango zenukeen bezala: '
            '«etxebizitza Sevillan», «zer gertatu zen PSOErekin» edo «legeak '
            'Rajoyrekin». Gaiaren, alderdiaren, eremuaren eta dataren '
            'araberako iragazkiak ere badaude.',
      ],
  'Lo que prometió cada partido y si lo cumple: verde si está cumplido, '
          'amarillo si va a medias y gris si no se ha cumplido.':
      [
        "El que va prometre cada partit i si ho compleix: verd si està "
            "complert, groc si va a mitges i gris si no s'ha complert.",
        'O que prometeu cada partido e se o cumpre: verde se está cumprido, '
            'amarelo se vai a medias e gris se non se cumpriu.',
        'Alderdi bakoitzak agindutakoa eta betetzen duen: berdea, beteta '
            'badago; horia, erdizka badoa; eta grisa, bete ez bada.',
      ],
  'Agranda la letra, elige tu zona y los partidos que quieres seguir, y '
          'avísanos si ves algún fallo. Puedes volver a ver esta guía desde ahí.':
      [
        "Fes la lletra més gran, tria la teva zona i els partits que vols "
            "seguir, i avisa'ns si veus algun error. Pots tornar a veure "
            "aquesta guia des d'allà.",
        'Agranda a letra, escolle a túa zona e os partidos que queres '
            'seguir, e avísanos se ves algún erro. Podes volver ver esta guía '
            'desde aí.',
        'Handitu letra, aukeratu zure eremua eta jarraitu nahi dituzun '
            'alderdiak, eta abisatu akatsen bat ikusten baduzu. Hortik gida '
            'hau berriro ikus dezakezu.',
      ],

  // Bitácora (pestaña)
  'Todo lo ocurrido desde las elecciones del 29 de noviembre de 2026. '
          'Pregunta como lo dirías: «qué pasó con el PSOE», «Senado», '
          '«vivienda con Rajoy».':
      [
        "Tot el que ha passat des de les eleccions del 29 de novembre de "
            "2026. Pregunta com ho diries: «què va passar amb el PSOE», "
            "«Senat», «habitatge amb Rajoy».",
        'Todo o ocorrido desde as eleccións do 29 de novembro de 2026. '
            'Pregunta como o dirías: «que pasou co PSOE», «Senado», «vivenda '
            'con Rajoy».',
        '2026ko azaroaren 29ko hauteskundeetatik gertatutako guztia. Galdetu '
            'esango zenukeen bezala: «zer gertatu zen PSOErekin», «Senatua», '
            '«etxebizitza Rajoyrekin».',
      ],
  'Buscar en la Bitácora': ['Cercar a la Bitácora', 'Buscar na Bitácora', 'Bilatu Bitácoran'],
  'Borrar': ['Esborrar', 'Borrar', 'Ezabatu'],
  'Filtros': ['Filtres', 'Filtros', 'Iragazkiak'],
  'No hay nada con esa búsqueda': [
    'No hi ha res amb aquesta cerca',
    'Non hai nada con esa busca',
    'Bilaketa horrekin ez dago ezer',
  ],
  'De momento la Bitácora empieza el 29 de noviembre de 2026. Iremos '
          'añadiendo legislaturas anteriores.':
      [
        "De moment la Bitácora comença el 29 de novembre de 2026. Anirem "
            "afegint legislatures anteriors.",
        'Polo de agora a Bitácora comeza o 29 de novembro de 2026. Iremos '
            'engadindo lexislaturas anteriores.',
        'Oraingoz Bitácora 2026ko azaroaren 29an hasten da. Aurreko '
            'legegintzaldiak gehituko ditugu.',
      ],
  'Solo oficial': ['Només oficial', 'Só oficial', 'Ofiziala soilik'],
  'Solo contrastado': ['Només contrastat', 'Só contrastado', 'Egiaztatua soilik'],
  'Quitar todos': ['Treure-ho tot', 'Quitar todos', 'Kendu guztiak'],
  'Tipo': ['Tipus', 'Tipo', 'Mota'],
  'Tema': ['Tema', 'Tema', 'Gaia'],
  'Partido': ['Partit', 'Partido', 'Alderdia'],
  'Zona afectada': ['Zona afectada', 'Zona afectada', 'Eragindako eremua'],
  'Solo lo que afecta en concreto a esa zona. Lo que afecta a todo el '
          'país sale sin este filtro.':
      [
        "Només el que afecta en concret aquesta zona. El que afecta tot el "
            "país surt sense aquest filtre.",
        'Só o que afecta en concreto a esa zona. O que afecta a todo o país '
            'sae sen este filtro.',
        'Eremu horri zehazki eragiten diona soilik. Herrialde osoari '
            'eragiten diona iragazki hau gabe ateratzen da.',
      ],
  'Época': ['Època', 'Época', 'Garaia'],
  'Elegir fechas': ['Triar dates', 'Escoller datas', 'Aukeratu datak'],
  'Origen': ['Origen', 'Orixe', 'Jatorria'],
  'Los filtros se suman a lo que escribas en el buscador.': [
    "Els filtres se sumen al que escriguis al cercador.",
    'Os filtros súmanse ao que escribas no buscador.',
    'Iragazkiak bilatzailean idazten duzunari gehitzen zaizkio.',
  ],
  'Aplicar': ['Aplicar', 'Aplicar', 'Aplikatu'],

  // Elecciones
  'Resultados por provincia': [
    'Resultats per província',
    'Resultados por provincia',
    'Emaitzak probintziaka',
  ],
  'Cada provincia elige un número fijo de diputados según su población. '
          'Toca una para ver cuántos votos sacó cada partido.':
      [
        "Cada província tria un nombre fix de diputats segons la seva "
            "població. Toca'n una per veure quants vots va treure cada partit.",
        'Cada provincia elixe un número fixo de deputados segundo a súa '
            'poboación. Toca unha para ver cantos votos sacou cada partido.',
        'Probintzia bakoitzak diputatu kopuru finko bat aukeratzen du, bere '
            'biztanleriaren arabera. Ukitu bat alderdi bakoitzak zenbat boto '
            'lortu zituen ikusteko.',
      ],
  'Fuentes': ['Fonts', 'Fontes', 'Iturriak'],
  'Sin datos todavía': ['Encara sense dades', 'Aínda sen datos', 'Daturik ez oraindik'],
  '{n} diputados': ['{n} diputats', '{n} deputados', '{n} diputatu'],
  '1 diputado': ['1 diputat', '1 deputado', 'Diputatu 1'],
  'Elige {n} diputados de los 350 del Congreso.': [
    'Tria {n} diputats dels 350 del Congrés.',
    'Elixe {n} deputados dos 350 do Congreso.',
    'Kongresuko 350 diputatuetatik {n} aukeratzen ditu.',
  ],
  'Elige 1 diputado de los 350 del Congreso.': [
    'Tria 1 diputat dels 350 del Congrés.',
    'Elixe 1 deputado dos 350 do Congreso.',
    'Kongresuko 350 diputatuetatik 1 aukeratzen du.',
  ],
  'Escrutado: {n} %': ['Escrutat: {n} %', 'Escrutado: {n} %', 'Zenbatuta: % {n}'],
  'Participación: {n} %': ['Participació: {n} %', 'Participación: {n} %', 'Parte-hartzea: % {n}'],
  'Votos válidos: {n}': ['Vots vàlids: {n}', 'Votos válidos: {n}', 'Baliozko botoak: {n}'],
  'Datos provisionales del recuento. Cuando la Junta Electoral publique '
          'los definitivos en el BOE, se actualizan solos.':
      [
        "Dades provisionals del recompte. Quan la Junta Electoral publiqui "
            "els definitius al BOE, s'actualitzaran sols.",
        'Datos provisionais do reconto. Cando a Xunta Electoral publique os '
            'definitivos no BOE, actualízanse sós.',
        'Zenbaketaren behin-behineko datuak. Hauteskunde Batzordeak behin '
            'betikoak BOEn argitaratzen dituenean, berez eguneratuko dira.',
      ],
  'Votos por partido': ['Vots per partit', 'Votos por partido', 'Botoak alderdika'],
  'Escaños': ['Escons', 'Escanos', 'Eserlekuak'],
  '% voto': ['% vot', '% voto', 'Botoen %'],
  'Se presentó como «{n}»': [
    'Es va presentar com a «{n}»',
    'Presentouse como «{n}»',
    '«{n}» izenarekin aurkeztu zen',
  ],
  '{n} votos': ['{n} vots', '{n} votos', '{n} boto'],

  // Gobierno
  'Gobierno': ['Govern', 'Goberno', 'Gobernua'],
  'Hasta el nuevo Gobierno': [
    'Fins al nou Govern',
    'Ata o novo Goberno',
    'Gobernu berria arte',
  ],
  'Así queda el Congreso': [
    'Així queda el Congrés',
    'Así queda o Congreso',
    'Horrela geratzen da Kongresua',
  ],
  'Sin escaño': ['Sense escó', 'Sen escano', 'Eserlekurik gabe'],
  '{n} candidaturas no lograron ningún diputado. Las que más votos '
          'sacaron:':
      [
        "{n} candidatures no van aconseguir cap diputat. Les que més vots "
            "van treure:",
        '{n} candidaturas non lograron ningún deputado. As que máis votos '
            'sacaron:',
        '{n} hautagaitzak ez zuten diputaturik lortu. Boto gehien lortu '
            'zituztenak:',
      ],
  'Mayoría: {n}': ['Majoria: {n}', 'Maioría: {n}', 'Gehiengoa: {n}'],

  // Hecho
  'Hecho': ['Fet', 'Feito', 'Gertaera'],
  'Qué ha pasado': ['Què ha passat', 'Que pasou', 'Zer gertatu da'],
  '¿Y esto qué significa?': ['I això què vol dir?', 'E isto que significa?', 'Eta honek zer esan nahi du?'],
  'Dato tomado de un documento oficial.': [
    "Dada presa d'un document oficial.",
    'Dato tomado dun documento oficial.',
    'Agiri ofizial batetik hartutako datua.',
  ],
  'Dato confirmado por varios medios. Cuando se publique el documento '
          'oficial, lo enlazaremos aquí.':
      [
        "Dada confirmada per diversos mitjans. Quan es publiqui el document "
            "oficial, l'enllaçarem aquí.",
        'Dato confirmado por varios medios. Cando se publique o documento '
            'oficial, ligarémolo aquí.',
        'Hainbat hedabidek baieztatutako datua. Agiri ofiziala argitaratzen '
            'denean, hemen estekatuko dugu.',
      ],

  // Hoy
  'Viendo: todo el país': ['Veient: tot el país', 'Vendo: todo o país', 'Ikusten: herrialde osoa'],
  'Cambiar': ['Canviar', 'Cambiar', 'Aldatu'],
  'Solo publicamos hechos oficiales o confirmados por varios medios de '
          'distintas líneas. Nada de rumores.':
      [
        "Només publiquem fets oficials o confirmats per diversos mitjans de "
            "línies diferents. Res de rumors.",
        'Só publicamos feitos oficiais ou confirmados por varios medios de '
            'distintas liñas. Nada de rumores.',
        'Gertaera ofizialak edo ildo desberdineko hainbat hedabidek '
            'baieztatuak soilik argitaratzen ditugu. Zurrumururik ez.',
      ],

  // Leyes
  'En trámite': ['En tràmit', 'En trámite', 'Izapidetzen'],
  'Aprobada': ['Aprovada', 'Aprobada', 'Onartua'],
  'A favor': ['A favor', 'A favor', 'Alde'],
  'En contra': ['En contra', 'En contra', 'Aurka'],
  'Abstención': ['Abstenció', 'Abstención', 'Abstentzioa'],
  'Lo que se vota y se aprueba, explicado en español normal.': [
    "El que es vota i s'aprova, explicat amb paraules senzilles.",
    'O que se vota e se aproba, explicado con palabras sinxelas.',
    'Bozkatzen eta onartzen dena, hitz errazekin azalduta.',
  ],
  'Aún no hay leyes nuevas': ['Encara no hi ha lleis noves', 'Aínda non hai leis novas', 'Oraindik ez dago lege berririk'],
  'Ley': ['Llei', 'Lei', 'Legea'],
  'El BOE en español normal': ['El BOE en paraules senzilles', 'O BOE en palabras sinxelas', 'BOE hitz errazekin'],
  'A quién afecta': ['A qui afecta', 'A quen afecta', 'Nori eragiten dio'],
  'Cómo se votó': ['Com es va votar', 'Como se votou', 'Nola bozkatu zen'],
  'Por qué votó así cada partido': [
    'Per què va votar així cada partit',
    'Por que votou así cada partido',
    'Zergatik bozkatu zuen horrela alderdi bakoitzak',
  ],

  // Partidos
  'Buscar partido': ['Cercar partit', 'Buscar partido', 'Bilatu alderdia'],
  'No hay ningún partido con ese nombre.': [
    'No hi ha cap partit amb aquest nom.',
    'Non hai ningún partido con ese nome.',
    'Ez dago izen hori duen alderdirik.',
  ],
  'Dejar de seguir': ['Deixar de seguir', 'Deixar de seguir', 'Utzi jarraitzeari'],
  'Seguir': ['Seguir', 'Seguir', 'Jarraitu'],
  'Sigues a este partido': ['Segueixes aquest partit', 'Segues este partido', 'Alderdi honi jarraitzen diozu'],
  'Seguir a este partido': ['Seguir aquest partit', 'Seguir este partido', 'Jarraitu alderdi honi'],
  'Elecciones del 29-N': ['Eleccions del 29-N', 'Eleccións do 29-N', 'Azaroaren 29ko hauteskundeak'],
  'del voto': ['del vot', 'do voto', 'botoen'],
  'Los mismos escaños que en 2023.': [
    "Els mateixos escons que el 2023.",
    'Os mesmos escanos ca en 2023.',
    '2023an bezainbeste eserleku.',
  ],
  'No obtuvo ningún diputado.': [
    'No va obtenir cap diputat.',
    'Non obtivo ningún deputado.',
    'Ez zuen diputaturik lortu.',
  ],
  'Datos provisionales.': ['Dades provisionals.', 'Datos provisionais.', 'Behin-behineko datuak.'],
  'Noticias': ['Notícies', 'Noticias', 'Albisteak'],
  'Todavía no hay noticias verificadas de este partido. Aparecerán aquí en '
          'cuanto las haya.':
      [
        "Encara no hi ha notícies verificades d'aquest partit. Apareixeran "
            "aquí tan bon punt n'hi hagi.",
        'Aínda non hai noticias verificadas deste partido. Aparecerán aquí '
            'en canto as haxa.',
        'Oraindik ez dago alderdi honen albiste egiaztaturik. Daudenean '
            'hemen agertuko dira.',
      ],
  'Promesas': ['Promeses', 'Promesas', 'Promesak'],
  'Estamos pasando a limpio su programa electoral. Solo publicaremos '
          'promesas que podamos citar del programa oficial.':
      [
        "Estem passant a net el seu programa electoral. Només publicarem "
            "promeses que puguem citar del programa oficial.",
        'Estamos pasando a limpo o seu programa electoral. Só publicaremos '
            'promesas que poidamos citar do programa oficial.',
        'Haren hauteskunde-programa garbira pasatzen ari gara. Programa '
            'ofizialetik aipa ditzakegun promesak soilik argitaratuko ditugu.',
      ],

  // Reportar
  'Un dato está mal o falta': [
    'Una dada està malament o falta',
    'Un dato está mal ou falta',
    'Datu bat okerra da edo falta da',
  ],
  'La app falla o se ve mal': [
    "L'app falla o es veu malament",
    'A app falla ou vese mal',
    'Aplikazioak huts egiten du edo gaizki ikusten da',
  ],
  'Tengo una idea': ['Tinc una idea', 'Teño unha idea', 'Ideia bat dut'],
  'Texto copiado': ['Text copiat', 'Texto copiado', 'Testua kopiatuta'],
  'Gracias por ayudarnos a que Bitácora sea fiable. Cuéntanos qué has visto '
          'con tus palabras: no hace falta saber de informática.':
      [
        "Gràcies per ajudar-nos a fer que Bitácora sigui fiable. Explica'ns "
            "què has vist amb les teves paraules: no cal saber d'informàtica.",
        'Grazas por axudarnos a que Bitácora sexa fiable. Cóntanos que viches '
            'coas túas palabras: non fai falta saber de informática.',
        'Eskerrik asko Bitácora fidagarria izaten laguntzeagatik. Kontaiguzu '
            'zer ikusi duzun zure hitzekin: ez da informatikaz jakin behar.',
      ],
  '¿Qué quieres contarnos?': ['Què ens vols explicar?', 'Que nos queres contar?', 'Zer kontatu nahi diguzu?'],
  'Qué pasa': ['Què passa', 'Que pasa', 'Zer gertatzen da'],
  'Dónde lo has visto (opcional)': [
    "On ho has vist (opcional)",
    'Onde o viches (opcional)',
    'Non ikusi duzu (aukerakoa)',
  ],
  'Enlace a una fuente (opcional)': [
    'Enllaç a una font (opcional)',
    'Ligazón a unha fonte (opcional)',
    'Iturri baterako esteka (aukerakoa)',
  ],
  'Ej.: la página del BOE o de un periódico': [
    "P. ex.: la pàgina del BOE o d'un diari",
    'Ex.: a páxina do BOE ou dun xornal',
    'Adib.: BOEren edo egunkari baten orria',
  ],
  'Enviar': ['Enviar', 'Enviar', 'Bidali'],
  'Copiar el texto': ['Copiar el text', 'Copiar o texto', 'Kopiatu testua'],
  'Al pulsar «Enviar» se abre GitHub, la web donde está el código de la '
          'app, con tu aviso ya escrito. Allí se publica y cualquiera puede ver '
          'cómo se resuelve. Hace falta una cuenta gratuita de GitHub. Si no la '
          'tienes, copia el texto y compártelo por donde prefieras.':
      [
        "En prémer «Enviar» s'obre GitHub, el web on hi ha el codi de l'app, "
            "amb el teu avís ja escrit. Allà es publica i qualsevol pot veure "
            "com es resol. Cal un compte gratuït de GitHub. Si no en tens, "
            "copia el text i comparteix-lo per on prefereixis.",
        'Ao premer «Enviar» ábrese GitHub, a web onde está o código da app, '
            'co teu aviso xa escrito. Alí publícase e calquera pode ver como '
            'se resolve. Fai falta unha conta gratuíta de GitHub. Se non a '
            'tes, copia o texto e compárteo por onde prefiras.',
        '«Bidali» sakatzean GitHub irekiko da, aplikazioaren kodea dagoen '
            'webgunea, zure abisua idatzita duela. Han argitaratzen da, eta '
            'edonork ikus dezake nola konpontzen den. GitHubeko doako kontu '
            'bat behar da. Ez baduzu, kopiatu testua eta partekatu nahi duzun '
            'bidetik.',
      ],
  'No escribas datos personales: el aviso es público.': [
    "No escriguis dades personals: l'avís és públic.",
    'Non escribas datos persoais: o aviso é público.',
    'Ez idatzi datu pertsonalik: abisua publikoa da.',
  ],

  // Rumbo
  'Sin cumplir': ['Sense complir', 'Sen cumprir', 'Bete gabe'],
  'A medias': ['A mitges', 'A medias', 'Erdizka'],
  'Cumplida': ['Complerta', 'Cumprida', 'Beteta'],
  'Lo que prometió cada partido en campaña y si lo cumple.': [
    'El que va prometre cada partit en campanya i si ho compleix.',
    'O que prometeu cada partido en campaña e se o cumpre.',
    'Alderdi bakoitzak kanpainan agindutakoa eta betetzen duen.',
  ],
  'Preparando las promesas': ['Preparant les promeses', 'Preparando as promesas', 'Promesak prestatzen'],
  'Partidos con escaño': ['Partits amb escó', 'Partidos con escano', 'Eserlekua duten alderdiak'],
  'Estos partidos no tienen diputados en el Congreso, así que no pueden '
          'votar leyes ni aprobar lo que prometieron. Guardamos su programa para '
          'que puedas consultarlo y compararlo, pero no medimos si lo cumplen.':
      [
        "Aquests partits no tenen diputats al Congrés, així que no poden "
            "votar lleis ni aprovar el que van prometre. Desem el seu programa "
            "perquè el puguis consultar i comparar, però no mesurem si el "
            "compleixen.",
        'Estes partidos non teñen deputados no Congreso, así que non poden '
            'votar leis nin aprobar o que prometeron. Gardamos o seu programa '
            'para que poidas consultalo e comparalo, pero non medimos se o '
            'cumpren.',
        'Alderdi hauek ez dute diputaturik Kongresuan; beraz, ezin dituzte '
            'legeak bozkatu ezta agindutakoa onartu ere. Haien programa '
            'gordetzen dugu kontsultatu eta alderatu ahal izateko, baina ez '
            'dugu neurtzen betetzen duten.',
      ],
  'Cómo lo medimos': ['Com ho mesurem', 'Como o medimos', 'Nola neurtzen dugun'],
  'Programa en revisión · sin escaño': [
    'Programa en revisió · sense escó',
    'Programa en revisión · sen escano',
    'Programa berrikusten · eserlekurik gabe',
  ],
  'Programa en revisión': ['Programa en revisió', 'Programa en revisión', 'Programa berrikusten'],
  'Promesa': ['Promesa', 'Promesa', 'Promesa'],
  'Lo que dice el programa': ['El que diu el programa', 'O que di o programa', 'Programak dioena'],
  'Cómo va': ['Com va', 'Como vai', 'Nola doa'],
  'Qué supone': ['Què suposa', 'Que supón', 'Zer dakar'],

  // Tu zona
  'Lo que afecta a todo el país te llega siempre. Si eliges zonas, verás '
          'además lo que les afecta solo a ellas, y nada de otras zonas.':
      [
        "El que afecta tot el país t'arriba sempre. Si tries zones, veuràs "
            "a més el que només les afecta a elles, i res d'altres zones.",
        'O que afecta a todo o país chégache sempre. Se escolles zonas, '
            'verás ademais o que lles afecta só a elas, e nada doutras zonas.',
        'Herrialde osoari eragiten diona beti iritsiko zaizu. Eremuak '
            'aukeratzen badituzu, haiei bakarrik eragiten diena ere ikusiko '
            'duzu, eta beste eremuetakorik ez.',
      ],
  'Ves lo de todas las provincias': [
    'Veus el de totes les províncies',
    'Ves o de todas as provincias',
    'Probintzia guztietakoa ikusten duzu',
  ],
  'Elige provincias o comunidades': [
    'Tria províncies o comunitats',
    'Escolle provincias ou comunidades',
    'Aukeratu probintziak edo erkidegoak',
  ],
  'Los avisos al móvil usarán esta misma elección cuando lleguen.': [
    'Els avisos al mòbil faran servir aquesta mateixa tria quan arribin.',
    'Os avisos ao móbil usarán esta mesma escolla cando cheguen.',
    'Mugikorreko abisuek aukera bera erabiliko dute iristen direnean.',
  ],
  'Toda la comunidad': ['Tota la comunitat', 'Toda a comunidade', 'Erkidego osoa'],
  '1 provincia': ['1 província', '1 provincia', 'Probintzia 1'],
  '{n} provincias': ['{n} províncies', '{n} provincias', '{n} probintzia'],

  // Comunes
  'Elecciones': ['Eleccions', 'Eleccións', 'Hauteskundeak'],
  'Votaciones': ['Votacions', 'Votacións', 'Bozketak'],
  'Dato oficial': ['Dada oficial', 'Dato oficial', 'Datu ofiziala'],
  'Dato contrastado en varios medios': [
    'Dada contrastada en diversos mitjans',
    'Dato contrastado en varios medios',
    'Hainbat hedabidetan egiaztatutako datua',
  ],
  'No se ha podido abrir el enlace': [
    "No s'ha pogut obrir l'enllaç",
    'Non se puido abrir a ligazón',
    'Ezin izan da esteka ireki',
  ],
};
