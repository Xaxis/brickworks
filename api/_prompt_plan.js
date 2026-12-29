// The house's quick builds written ahead, and the month they run beside
// (challengecycle, 2026-12-25; docs/CHALLENGES.md says why each is as it
// is). The one place their words and templates live:
//
//   api/_prompts.js       lays each week's template from it (HOUSE, templateText)
//   tools/challenges/plan_set.py
//                         sets them live by the same functions /admin calls
//                         (prompt_set, challenge_set, challenge_words_set),
//                         adding rows and never changing one
//   api/_prompts.js, api/_challenges.js
//                         a week's page and the month's link each other in
//                         plain words where a week says it runs beside one
//                         (beside)
//   api/_launch.js        PROPOSALS, each the owner's to accept on the
//                         Launch board; nothing here writes to a month set
//
// A week: its seed (the house's files for it, challenges.seed), its title
// and brief as /admin takes them (at most 80 and 600 characters), its
// Monday, and its template:
//
//   plate   the part it is built on, laid at the origin: {part, colour,
//           studs: [across x, across z] as laid, turned: a quarter round}
//   start   what is on the plate already, a stud at a time, as laid() lays
//           it: [part, colour, x, z, level, turned], x and z the stud from
//           the back left, level the plates above the plate's top, turned
//           quarters round (true is one)
//   under   what hangs under the plate, by LDraw position: [part, colour,
//           x, y, z, matrix] (a chassis' wheels, placed as LDraw's own
//           car.ldr places them)
//   posed   what sits on a joint of the start or a stud on its side, by
//           LDraw position, as under (a robot's arms, each socket on its
//           shoulder's ball; its eyes on its head's face studs:
//           tools/prompts_check.mjs holds each there)
//   words   its title and brief in German (du), French (vous) and Spanish
//           (tú), as supabase/challenge_words.sql gives them
//   beside  the month it runs beside, by its first day and title (month),
//           and a sentence for each page in each language (said.week,
//           said.month): on the week's page {month} is the month's title as
//           a link, on the month's {week} the week's
//
// No house entries: an example goes up only once it passes the showcase
// gate (docs/showcase/BAR.md), so these weeks start with their template
// alone, and say nothing they do not have.
//
// Pure data: no import, no read.

/// A quarter round, as LDraw's car.ldr turns its wheels onto 4600's pins.
const LEFT = "0 0 1 0 1 0 -1 0 0";
const RIGHT = "0 0 -1 0 1 0 1 0 0";
/// A part's top turned to the front (-Z), as a tile on a stud on a brick's face.
const FACING = "1 0 0 0 0 -1 0 1 0";
/// A no-break space, before French's colon and inside its guillemets.
const NB = "\u00a0";

export const WEEKS = [
  {
    seed: "rooftop", title: "Rooftop at midnight", starts_on: "2026-12-28",
    brief: "The last night of the year, up on a roof. The chimney is there: add a bench, a lamp, a telescope, a cat, "
      + "someone waiting for midnight. A 6×6 roof and ten minutes are enough.",
    plate: { part: "3958", colour: 72, studs: [6, 6] },
    start: [["3004", 320, 0, 0, 0], ["3004", 320, 0, 0, 3], ["3069b", 72, 0, 0, 6]],
    words: {
      de: { title: "Mitternacht auf dem Dach",
        brief: "Die letzte Nacht des Jahres, oben auf einem Dach. Der Schornstein steht schon: Stell eine Bank dazu, eine "
          + "Lampe, ein Fernrohr, eine Katze, jemanden, der auf Mitternacht wartet. Ein 6×6-Dach und zehn Minuten reichen." },
      fr: { title: "Minuit sur le toit",
        brief: "La dernière nuit de l’année, sur un toit. La cheminée est déjà là : ajoutez un banc, une lampe, une "
          + "lunette, un chat, quelqu’un qui attend minuit. Un toit 6×6 et dix minutes suffisent." },
      es: { title: "Medianoche en la azotea",
        brief: "La última noche del año, en lo alto de una azotea. La chimenea ya está: añade un banco, una farola, un "
          + "telescopio, un gato, alguien que espera la medianoche. Bastan una azotea de 6×6 y diez minutos." },
    },
  },
  {
    seed: "wheels", title: "Wheels", starts_on: "2027-01-04",
    brief: "Four wheels and a chassis are ready: build what rides on them. A car, a van, a tractor, a food truck, a moon "
      + "buggy. It rolls, so it can go into January's challenge, It moves, as well.",
    plate: { part: "3795", colour: 4, studs: [6, 2], turned: true },
    start: [],
    under: [
      ["4600", 72, 0, 8, -40, "1 0 0 0 1 0 0 0 1"], ["4600", 72, 0, 8, 40, "1 0 0 0 1 0 0 0 1"],
      ["4624", 71, -30, 14, -40, LEFT], ["3641", 0, -30, 14, -40, LEFT],
      ["4624", 71, 30, 14, -40, RIGHT], ["3641", 0, 30, 14, -40, RIGHT],
      ["4624", 71, -30, 14, 40, LEFT], ["3641", 0, -30, 14, 40, LEFT],
      ["4624", 71, 30, 14, 40, RIGHT], ["3641", 0, 30, 14, 40, RIGHT],
    ],
    beside: {
      month: { starts_on: "2027-01-01", title: "It moves" },
      said: { week: {
        en: "A car whose wheels turn is an entry to {month}: once yours is in the gallery, enter it there too.",
        de: "Ein Auto, dessen Räder sich drehen, ist ein Beitrag für {month}: Sobald deins in der Galerie ist, reich es dort auch ein.",
        fr: "Une voiture dont les roues tournent est une participation à {month}\u00a0: une fois la vôtre dans la galerie, "
          + "inscrivez-la aussi là-bas.",
        es: "Un coche cuyas ruedas giran es una participación en {month}: cuando el tuyo esté en la galería, inscríbelo allí también.",
      },
      month: {
        en: "A car whose wheels turn is an entry. To start on four wheels, build {week}, the quick build of 4 to 10 January.",
        de: "Ein Auto, dessen Räder sich drehen, ist ein Beitrag. Auf vier Rädern fängst du mit {week} an, dem Schnellbau vom "
          + "4. bis 10. Januar.",
        fr: "Une voiture dont les roues tournent est une participation. Pour partir de quatre roues, construisez {week}, la "
          + "construction express du 4 au 10 janvier.",
        es: "Un coche cuyas ruedas giran es una participación. Para empezar sobre cuatro ruedas, construye {week}, la construcción "
          + "rápida del 4 al 10 de enero.",
      } },
    },
    words: {
      de: { title: "Räder",
        brief: "Vier Räder und ein Fahrgestell sind fertig: Bau, was darauf fährt. Ein Auto, ein Lieferwagen, ein Traktor, "
          + "ein Imbisswagen, ein Mondauto. Es rollt, also kann es auch beim Wettbewerb im Januar mitmachen: Es bewegt sich." },
      fr: { title: "Des roues",
        brief: "Quatre roues et un châssis sont prêts : construisez ce qui roule dessus. Une voiture, une camionnette, "
          + "un tracteur, un camion-restaurant, un buggy lunaire. Il roule, alors il peut aussi entrer dans le défi de "
          + "janvier, Ça bouge." },
      es: { title: "Ruedas",
        brief: "Cuatro ruedas y un chasis ya están listos: construye lo que va encima. Un coche, una furgoneta, un tractor, "
          + "un food truck, un buggy lunar. Rueda, así que también puede entrar en el desafío de enero, Se mueve." },
    },
  },
  {
    seed: "pets", title: "Pets", starts_on: "2027-01-11",
    brief: "A pet on a 4×4 plate: a cat on its mat, a dog by its bowl, a rabbit, a tortoise, a parrot. The mat and the "
      + "bowl are there. 1×1 round plates make good eyes and noses.",
    plate: { part: "3031", colour: 19, studs: [4, 4] },
    start: [["3068b", 70, 0, 2, 0], ["6141", 1, 3, 0, 0]],
    words: {
      de: { title: "Haustiere",
        brief: "Ein Haustier auf einer 4×4-Platte: eine Katze auf ihrer Decke, ein Hund neben seinem Napf, ein Kaninchen, "
          + "eine Schildkröte, ein Papagei. Decke und Napf sind schon da. Runde 1×1-Platten sind gute Augen und Nasen." },
      fr: { title: "Animaux de compagnie",
        brief: "Un animal sur une plaque 4×4 : un chat sur son tapis, un chien près de sa gamelle, un lapin, une "
          + "tortue, un perroquet. Le tapis et la gamelle sont là. Les plaques rondes 1×1 font de bons yeux et de bons nez." },
      es: { title: "Mascotas",
        brief: "Una mascota sobre una placa de 4×4: un gato en su alfombra, un perro junto a su cuenco, un conejo, una "
          + "tortuga, un loro. La alfombra y el cuenco ya están. Las placas redondas de 1×1 son buenos ojos y narices." },
    },
  },
  {
    seed: "breakfast", title: "Breakfast", starts_on: "2027-01-18",
    brief: "Breakfast on a 4×6 table: eggs, toast, pancakes, fruit, a pot of tea. A plate and a cup are laid already. "
      + "Tiles keep a top smooth: a tan 2×2 tile is toast, a yellow round tile on a white round plate is an egg.",
    plate: { part: "3032", colour: 70, studs: [6, 4] },
    start: [["14769", 15, 1, 1, 0], ["3062b", 15, 4, 1, 0]],
    words: {
      de: { title: "Frühstück",
        brief: "Frühstück auf einem 4×6-Tisch: Eier, Toast, Pfannkuchen, Obst, eine Kanne Tee. Ein Teller und eine Tasse "
          + "stehen schon da. Fliesen machen es glatt: Eine beige 2×2-Fliese ist Toast, eine gelbe runde Fliese auf einer "
          + "weißen runden Platte ein Ei." },
      fr: { title: "Petit déjeuner",
        brief: "Un petit déjeuner sur une table 4×6 : des œufs, des tartines, des crêpes, des fruits, une théière. "
          + "Une assiette et une tasse sont déjà mises. Les tuiles donnent un dessus lisse : une tuile 2×2 beige fait "
          + "une tartine, une tuile ronde jaune sur une plaque ronde blanche fait un œuf." },
      es: { title: "Desayuno",
        brief: "Un desayuno en una mesa de 4×6: huevos, tostadas, tortitas, fruta, una tetera. Ya hay un plato y una taza. "
          + "Las baldosas dejan la superficie lisa: una baldosa de 2×2 color arena es una tostada, una baldosa redonda "
          + "amarilla sobre una placa redonda blanca es un huevo." },
    },
  },
  {
    seed: "lighthouse", title: "Lighthouse", starts_on: "2027-01-25",
    brief: "A lighthouse on a rock in the sea, on a 4×4 plate: its first white ring is there. Build it up in red and "
      + "white, with a lamp at the top, a clear or yellow round brick. Up to 15 bricks tall.",
    plate: { part: "3031", colour: 1, studs: [4, 4] },
    start: [["3022", 72, 1, 1, 0], ["3024", 72, 0, 3, 0], ["3024", 72, 3, 0, 0], ["3941", 15, 1, 1, 1]],
    words: {
      de: { title: "Leuchtturm",
        brief: "Ein Leuchtturm auf einem Felsen im Meer, auf einer 4×4-Platte: Sein erster weißer Ring steht schon. Bau "
          + "ihn rot-weiß nach oben, mit einer Lampe an der Spitze, einem klaren oder gelben runden Stein. Bis zu 15 "
          + "Steine hoch." },
      fr: { title: "Phare",
        brief: "Un phare sur un rocher en mer, sur une plaque 4×4 : son premier anneau blanc est là. Montez-le en "
          + "rouge et blanc, avec une lampe au sommet, une brique ronde transparente ou jaune. Jusqu’à 15 briques de haut." },
      es: { title: "Faro",
        brief: "Un faro sobre una roca en el mar, en una placa de 4×4: su primer anillo blanco ya está. Súbelo en rojo y "
          + "blanco, con una lámpara arriba, un ladrillo redondo transparente o amarillo. Hasta 15 ladrillos de alto." },
    },
  },
  {
    seed: "tiny-town", title: "Tiny town", starts_on: "2027-02-01",
    brief: "A whole town on a 6×6 plate, at a tiny scale: a house is a 1×1 brick with a slope for a roof, a tree a green "
      + "round plate, a car a 1×1 tile. The main road is laid; build the town around it.",
    plate: { part: "3958", colour: 2, studs: [6, 6] },
    start: [["6636", 72, 0, 3, 0]],
    words: {
      de: { title: "Winzige Stadt",
        brief: "Eine ganze Stadt auf einer 6×6-Platte, ganz klein: Ein Haus ist ein 1×1-Stein mit einer Schräge als Dach, "
          + "ein Baum eine grüne runde Platte, ein Auto eine 1×1-Fliese. Die Hauptstraße liegt schon; bau die Stadt drum herum." },
      fr: { title: "Ville miniature",
        brief: "Toute une ville sur une plaque 6×6, en tout petit : une maison est une brique 1×1 avec une pente pour "
          + "toit, un arbre une plaque ronde verte, une voiture une tuile 1×1. La grand-rue est posée ; construisez la "
          + "ville autour." },
      es: { title: "Ciudad diminuta",
        brief: "Una ciudad entera en una placa de 6×6, a escala diminuta: una casa es un ladrillo de 1×1 con una pendiente "
          + "por tejado, un árbol una placa redonda verde, un coche una baldosa de 1×1. La calle mayor ya está; construye la "
          + "ciudad a su alrededor." },
    },
  },
  {
    seed: "flowers", title: "Flowers for someone", starts_on: "2027-02-08",
    brief: "Flowers in a pot, for someone or for your own window: tulips, a cactus, a sunflower, a little tree. One pot "
      + "is on the 2×4 sill and there is room for another. A 1×1 plate with five petals is one flower.",
    plate: { part: "3020", colour: 15, studs: [4, 2] },
    start: [["3941", 484, 0, 0, 0]],
    words: {
      de: { title: "Blumen für jemanden",
        brief: "Blumen im Topf, für jemanden oder fürs eigene Fenster: Tulpen, ein Kaktus, eine Sonnenblume, ein kleiner "
          + "Baum. Ein Topf steht auf der 2×4-Fensterbank, und für einen zweiten ist Platz. Eine 1×1-Platte mit fünf "
          + "Blütenblättern ist eine Blume." },
      fr: { title: "Des fleurs pour quelqu’un",
        brief: "Des fleurs en pot, pour quelqu’un ou pour votre fenêtre : des tulipes, un cactus, un tournesol, un "
          + "petit arbre. Un pot est sur le rebord 2×4, et il reste de la place pour un autre. Une plaque 1×1 à cinq "
          + "pétales fait une fleur." },
      es: { title: "Flores para alguien",
        brief: "Flores en una maceta, para alguien o para tu ventana: tulipanes, un cactus, un girasol, un arbolito. Hay "
          + "una maceta en el alféizar de 2×4 y sitio para otra. Una placa de 1×1 con cinco pétalos es una flor." },
    },
  },
  {
    seed: "landing", title: "Landing site", starts_on: "2027-02-15",
    brief: "Somewhere far from here, on an 8×8 plate: a lander on its legs, a rover, a dome to live in, a flag. The "
      + "landing pad is laid already.",
    plate: { part: "41539", colour: 484, studs: [8, 8] },
    start: [["3068b", 72, 2, 2, 0], ["3068b", 72, 4, 2, 0], ["3068b", 72, 2, 4, 0], ["3068b", 72, 4, 4, 0]],
    words: {
      de: { title: "Landeplatz",
        brief: "Irgendwo weit weg, auf einer 8×8-Platte: eine Landefähre auf ihren Beinen, ein Rover, eine Kuppel zum "
          + "Wohnen, eine Flagge. Die Landefläche liegt schon." },
      fr: { title: "Site d’atterrissage",
        brief: "Quelque part très loin d’ici, sur une plaque 8×8 : un atterrisseur sur ses pieds, un rover, un dôme "
          + "où vivre, un drapeau. L’aire d’atterrissage est déjà posée." },
      es: { title: "Lugar de aterrizaje",
        brief: "En algún lugar muy lejos de aquí, en una placa de 8×8: un módulo de aterrizaje sobre sus patas, un rover, "
          + "una cúpula para vivir, una bandera. La plataforma de aterrizaje ya está." },
    },
  },
  // From here (weeks0222, 2026-12-29), beside the owner's February and March:
  // the first is Tiny homes' way in, the second Robots and mechs', as Wheels
  // is It moves'.
  // A treehouse, one of the homes the month's own brief names, as Wheels'
  // car is It moves': not a room on a plate, which Habitat (23 November)
  // asked for already.
  {
    seed: "treehouse", title: "Treehouse", starts_on: "2027-02-22",
    brief: "A treehouse on a 6×6 plate: the trunk is up, the floor is on it and two walls stand in one corner. Leave the "
      + "other two sides open so you can see in, then give it a bed, a lamp, a roof that lifts off and a ladder down to the "
      + "grass. Open like this, it can go into the monthly challenge, Tiny homes, as well.",
    plate: { part: "3958", colour: 2, studs: [6, 6] },
    // Its trunk (three round bricks), its floor on the trunk, and the walls of
    // the back left corner, two bricks high, their corners crossed.
    start: [
      ["3941", 70, 2, 2, 0], ["3941", 70, 2, 2, 3], ["3941", 70, 2, 2, 6], ["3031", 28, 1, 1, 9],
      ["3010", 19, 1, 1, 10], ["3622", 19, 1, 2, 10, true], ["3010", 19, 1, 1, 13, true], ["3622", 19, 2, 1, 13],
    ],
    beside: {
      month: { starts_on: "2027-02-01", title: "Tiny homes" },
      said: { week: {
        en: "A treehouse you can see into is an entry to {month}: once yours is in the gallery, enter it there too.",
        de: "Ein Baumhaus, in das man hineinsieht, ist ein Beitrag für {month}: Sobald deins in der Galerie ist, reich es dort "
          + "auch ein.",
        fr: `Une cabane dans l’arbre dont on voit l’intérieur est une participation à {month}${NB}: une fois la vôtre dans la `
          + "galerie, inscrivez-la aussi là-bas.",
        es: "Una casa del árbol que deja ver su interior es una participación en {month}: cuando la tuya esté en la galería, "
          + "inscríbela allí también.",
      },
      month: {
        en: "A treehouse, open to see into, is an entry. To start from a trunk with its floor already up, build {week}, the "
          + "quick build of 22 to 28 February.",
        de: "Ein Baumhaus, offen zum Hineinsehen, ist ein Beitrag. Mit einem Stamm, auf dem der Boden schon liegt, fängst du "
          + "mit {week} an, dem Schnellbau vom 22. bis 28. Februar.",
        fr: "Une cabane dans l’arbre, ouverte pour qu’on en voie l’intérieur, est une participation. Pour partir d’un tronc "
          + "avec son plancher déjà posé, construisez {week}, la construction express du 22 au 28 février.",
        es: "Una casa del árbol, abierta para ver su interior, es una participación. Para empezar con un tronco que ya tiene "
          + "el suelo encima, construye {week}, la construcción rápida del 22 al 28 de febrero.",
      } },
    },
    words: {
      de: { title: "Baumhaus",
        brief: "Ein Baumhaus auf einer 6×6-Platte: Der Stamm steht, der Boden liegt darauf, und in einer Ecke stehen zwei "
          + "Wände. Lass die anderen beiden Seiten offen, damit man hineinsieht, und gib ihm ein Bett, eine Lampe, ein Dach "
          + "zum Abnehmen und eine Leiter hinunter ins Gras. So offen kann es auch beim Monatswettbewerb „Tiny homes“ "
          + "mitmachen." },
      fr: { title: "Cabane dans l’arbre",
        brief: `Une cabane dans l’arbre sur une plaque 6×6${NB}: le tronc est debout, le plancher est posé dessus et deux `
          + "murs se dressent dans un coin. Laissez les deux autres côtés ouverts pour qu’on voie l’intérieur, puis "
          + "donnez-lui un lit, une lampe, un toit qui se soulève et une échelle pour descendre dans l’herbe. Ouverte "
          + `ainsi, elle peut aussi participer au défi du mois, «${NB}Tiny homes${NB}».` },
      es: { title: "Casa del árbol",
        brief: "Una casa del árbol sobre una placa de 6×6: el tronco ya está en pie, el suelo encima y dos paredes en una "
          + "esquina. Deja los otros dos lados abiertos para que se vea el interior y luego dale una cama, una lámpara, un "
          + "tejado que se pueda quitar y una escalera de mano para bajar a la hierba. Abierta así, también puede "
          + "participar en el desafío del mes, «Tiny homes»." },
    },
  },
  {
    seed: "robot", title: "Little robot", starts_on: "2027-03-01",
    brief: "A little robot on a 4×4 plate, its arms already on ball joints: drag one and it turns. Give it hands, an "
      + "antenna, a backpack and a job, then a pose that shows what it is doing: waving, carrying something, pointing the "
      + "way. A robot that poses can go into the monthly challenge, Robots and mechs, as well.",
    plate: { part: "3031", colour: 73, studs: [4, 4] },
    // Its legs, its body, its shoulders (Joint-8 balls, the left's turned to
    // point left, one quarter, and the right's right, three) and its head, a
    // brick with two studs on its face.
    start: [["3004", 72, 1, 1, 0, true], ["3004", 72, 2, 1, 0, true], ["3003", 15, 1, 1, 3],
      ["14417", 72, 1, 1, 6, 1], ["14417", 72, 2, 1, 6, 3], ["11211", 15, 1, 2, 7]],
    // Its arms, each socket on its shoulder's ball (at x -30 and 30, y -52;
    // 14418's socket is 30 along its own x, 4 down), turned about it as the
    // real socket turns (joint8socket1.dat: 35° either way in its plate's
    // plane, 5° out of it; any way round the ball's neck): the left spun a
    // quarter round the neck, its face to the front, then swung 35° up in its
    // plane as if waving; the right spun an eighth, then swung 35° down and
    // forward, at rest. Its eyes, two
    // round tiles on the head's two face studs (at x -10 and 10, y -70, z
    // -20), their tops to the front.
    posed: [["14418", 15, -54.57456, -69.20728, -4, "0.819152 0 0.573576 0.573576 0 -0.819152 0 1 0"],
      ["14418", 15, 54.57456, -42.661028, -14.995828,
        "-0.819152 0 -0.573576 -0.40558 0.707107 0.579228 0.40558 0.707107 -0.579228"],
      ["98138", 0, -10, -70, -28, FACING], ["98138", 0, 10, -70, -28, FACING]],
    beside: {
      month: { starts_on: "2027-03-01", title: "Robots and mechs" },
      said: { week: {
        en: "A robot that poses is an entry to {month}: once yours is in the gallery, enter it there too.",
        de: "Ein Roboter, der posiert, ist ein Beitrag für {month}: Sobald deiner in der Galerie ist, reich ihn dort auch ein.",
        fr: `Un robot qui prend la pose est une participation à {month}${NB}: une fois le vôtre dans la galerie, inscrivez-le `
          + "aussi là-bas.",
        es: "Un robot que posa es una participación en {month}: cuando el tuyo esté en la galería, inscríbelo allí también.",
      },
      month: {
        en: "A small robot that poses is an entry. To start from arms already on ball joints, build {week}, the quick build "
          + "of 1 to 7 March.",
        de: "Ein kleiner Roboter, der posiert, ist ein Beitrag. Mit Armen, die schon auf Kugelgelenken sitzen, fängst du mit "
          + "{week} an, dem Schnellbau vom 1. bis 7. März.",
        fr: "Un petit robot qui prend la pose est une participation. Pour partir de bras déjà montés sur rotules, construisez "
          + "{week}, la construction express du 1er au 7 mars.",
        es: "Un robot pequeño que posa es una participación. Para empezar con los brazos ya en rótulas, construye {week}, la "
          + "construcción rápida del 1 al 7 de marzo.",
      } },
    },
    words: {
      de: { title: "Kleiner Roboter",
        brief: "Ein kleiner Roboter auf einer 4×4-Platte, seine Arme sitzen schon auf Kugelgelenken: Zieh an einem, und er "
          + "dreht sich. Gib ihm Hände, eine Antenne, einen Rucksack und eine Aufgabe, dann eine Pose, die zeigt, was er "
          + "gerade tut: winken, etwas tragen, den Weg zeigen. Ein Roboter, der posiert, kann auch beim Monatswettbewerb "
          + "„Robots and mechs“ mitmachen." },
      fr: { title: "Petit robot",
        brief: `Un petit robot sur une plaque 4×4, les bras déjà sur des rotules${NB}: faites-en glisser un et il tourne. `
          + "Donnez-lui des mains, une antenne, un sac à dos et un métier, puis une pose qui montre ce qu’il fait"
          + `${NB}: il salue, il porte quelque chose, il montre le chemin. Un robot qui prend la pose peut aussi participer `
          + `au défi du mois, «${NB}Robots and mechs${NB}».` },
      es: { title: "Pequeño robot",
        brief: "Un pequeño robot sobre una placa de 4×4, con los brazos ya en rótulas: arrastra uno y gira. Dale manos, una "
          + "antena, una mochila y un oficio, y luego una pose que cuente lo que está haciendo: saludar, llevar algo, "
          + "señalar el camino. Un robot que posa también puede participar en el desafío del mes, «Robots and mechs»." },
    },
  },
  {
    seed: "volcano", title: "Volcano", starts_on: "2027-03-08",
    brief: "A volcano on a 6×8 plate: the lava is already coming up through two layers of rock, each a stud in from the "
      + "one below. Give the mountain its sides with slopes on each step, let the lava run down one of them to the plain, "
      + "and put smoke over the top. Transparent orange and red parts make lava glow.",
    plate: { part: "3036", colour: 28, studs: [8, 6], turned: true },
    // Two layers of rock round a column of lava that rises a brick above them.
    start: [["3001", 72, 0, 0, 0], ["3003", 72, 4, 0, 0], ["3003", 72, 0, 2, 0], ["3003", 72, 4, 2, 0],
      ["3003", 72, 0, 4, 0], ["3001", 72, 2, 4, 0],
      ["3010", 72, 1, 1, 3], ["3010", 72, 1, 4, 3], ["3004", 72, 1, 2, 3, true], ["3004", 72, 4, 2, 3, true],
      ["3941", 57, 2, 2, 0], ["3941", 57, 2, 2, 3], ["3941", 57, 2, 2, 6]],
    words: {
      de: { title: "Vulkan",
        brief: "Ein Vulkan auf einer 6×8-Platte: Die Lava steigt schon durch zwei Gesteinsschichten, jede eine Noppe "
          + "schmaler als die darunter. Gib dem Berg seine Hänge mit Dachsteinen auf jeder Stufe, lass die Lava an einem "
          + "davon hinab in die Ebene fließen und setz Rauch über den Gipfel. Transparente orange und rote Teile bringen Lava "
          + "zum Glühen." },
      fr: { title: "Volcan",
        brief: `Un volcan sur une plaque 6×8${NB}: la lave monte déjà à travers deux couches de roche, chacune plus étroite `
          + "d’un tenon que celle du dessous. Donnez ses flancs à la montagne avec des briques inclinées sur chaque marche, "
          + "laissez la lave descendre l’un d’eux jusqu’à la plaine et mettez de la fumée au sommet. Les pièces orange et "
          + "rouges transparentes font rougeoyer la lave." },
      es: { title: "Volcán",
        brief: "Un volcán sobre una placa de 6×8: la lava ya sube por dos capas de roca, cada una una espiga más estrecha "
          + "que la de abajo. Dale a la montaña sus laderas con tejas en cada escalón, deja que la lava baje por una de ellas "
          + "hasta la llanura y pon humo sobre la cima. Las piezas naranjas y rojas transparentes hacen brillar la lava." },
    },
  },
  {
    seed: "bridge", title: "Bridge", starts_on: "2027-03-15",
    brief: "Two banks with a stream between them, on a 2×8 plate: build a way across. A footbridge, an arch of stone, a "
      + "bridge with a lamp at each end and a rail to lean on. Start with one plate laid from bank to bank: held at both "
      + "ends, it crosses the gap.",
    plate: { part: "3034", colour: 2, studs: [8, 2] },
    start: [["3003", 28, 0, 0, 0], ["3003", 28, 0, 0, 3], ["3003", 28, 6, 0, 0], ["3003", 28, 6, 0, 3],
      ["3068b", 1, 2, 0, 0], ["3068b", 1, 4, 0, 0]],
    words: {
      de: { title: "Brücke",
        brief: "Zwei Ufer mit einem Bach dazwischen, auf einer 2×8-Platte: Bau einen Weg hinüber. Einen Steg, einen "
          + "Steinbogen, eine Brücke mit einer Laterne an jedem Ende und einem Geländer zum Anlehnen. Fang mit einer Platte "
          + "an, die von Ufer zu Ufer reicht: An beiden Enden gehalten, überspannt sie die Lücke." },
      fr: { title: "Pont",
        brief: `Deux berges et un ruisseau entre elles, sur une plaque 2×8${NB}: construisez un passage. Une passerelle, `
          + "une arche de pierre, un pont avec une lanterne à chaque bout et une rambarde où s’accouder. Commencez par une "
          + `plaque posée d’une berge à l’autre${NB}: tenue à ses deux bouts, elle franchit le vide.` },
      es: { title: "Puente",
        brief: "Dos orillas con un arroyo entre ellas, en una placa de 2×8: construye un paso. Una pasarela, un arco de "
          + "piedra, un puente con un farol en cada extremo y una barandilla para apoyarse. Empieza con una placa puesta de "
          + "orilla a orilla: sujeta por los dos extremos, salva el hueco." },
    },
  },
  {
    seed: "maze", title: "Maze", starts_on: "2027-03-22",
    brief: "A maze on an 8×8 plate. Its outer wall is up, with a way in at the front and a way out at the back. Build the "
      + "walls inside so that one path leads through, with dead ends to fool whoever tries it. Long 1×6 and 1×8 bricks "
      + "make quick walls.",
    plate: { part: "41539", colour: 19, studs: [8, 8] },
    start: [["3009", 72, 0, 0, 0], ["3005", 72, 7, 0, 0], ["3005", 72, 0, 7, 0], ["3009", 72, 2, 7, 0],
      ["3009", 72, 0, 1, 0, true], ["3009", 72, 7, 1, 0, true]],
    words: {
      de: { title: "Labyrinth",
        brief: "Ein Labyrinth auf einer 8×8-Platte. Die Außenmauer steht schon, mit einem Eingang vorn und einem Ausgang "
          + "hinten. Bau die Mauern innen so, dass ein Weg hindurchführt, mit Sackgassen, die jeden täuschen, der es "
          + "versucht. Lange 1×6- und 1×8-Steine sind schnelle Mauern." },
      fr: { title: "Labyrinthe",
        brief: "Un labyrinthe sur une plaque 8×8. Son mur extérieur est monté, avec une entrée devant et une sortie "
          + "derrière. Construisez les murs intérieurs pour qu’un seul chemin le traverse, avec des impasses pour piéger qui "
          + "s’y aventure. Les longues briques 1×6 et 1×8 font vite des murs." },
      es: { title: "Laberinto",
        brief: "Un laberinto en una placa de 8×8. Su muro exterior ya está, con una entrada delante y una salida detrás. "
          + "Construye los muros de dentro para que un solo camino lo atraviese, con callejones sin salida para engañar a "
          + "quien lo intente. Los ladrillos largos de 1×6 y 1×8 hacen muros rápidos." },
    },
  },
  {
    seed: "playground", title: "Playground", starts_on: "2027-03-29",
    brief: "A playground on a 4×8 plate, its sandpit already there. Add a slide, a seesaw, a climbing frame, a swing, a "
      + "bench for whoever is watching. Slopes make a good slide.",
    plate: { part: "3035", colour: 10, studs: [8, 4] },
    start: [["3710", 70, 0, 0, 0], ["3710", 70, 0, 3, 0], ["3024", 70, 0, 1, 0], ["3024", 70, 0, 2, 0],
      ["3024", 70, 3, 1, 0], ["3024", 70, 3, 2, 0], ["3068b", 19, 1, 1, 0]],
    words: {
      de: { title: "Spielplatz",
        brief: "Ein Spielplatz auf einer 4×8-Platte, der Sandkasten ist schon da. Bau eine Rutsche dazu, eine Wippe, ein "
          + "Klettergerüst, eine Schaukel, eine Bank für alle, die zuschauen. Dachsteine sind eine gute Rutsche." },
      fr: { title: "Aire de jeux",
        brief: "Une aire de jeux sur une plaque 4×8, son bac à sable déjà là. Ajoutez un toboggan, une bascule, une cage à "
          + "grimper, une balançoire, un banc pour ceux qui regardent. Les briques inclinées font un bon toboggan." },
      es: { title: "Parque infantil",
        brief: "Un parque infantil en una placa de 4×8, con el arenero ya puesto. Añade un tobogán, un balancín, una "
          + "estructura para trepar, un columpio, un banco para quien mire. Las tejas hacen un buen tobogán." },
    },
  },
];

/// The months the weeks run beside, as the owner's year of themes set them:
/// challenge 110, It moves, told since 1 December; 111, Tiny homes; 112,
/// Robots and mechs (read from challenge_list on 2026-12-29). The plan keeps
/// each as it is, words none, so plan_set.py holds each with nothing to
/// change. Their two groups are every challenge's: built by hand, and built
/// with the assistant.
const TOLD = "A crane that lifts, a drawbridge that drops, a car whose wheels turn. Build it to move with hinges, turntables, "
  + "pins and axles, and show it moving with Play.";
export const MONTHS = [
  { title: "It moves", starts_on: "2027-01-01", ends_on: "2027-01-31", brief: TOLD, most_parts: null, set_number: null, tested: false },
  { title: "Tiny homes", starts_on: "2027-02-01", ends_on: "2027-02-28",
    brief: "A whole home on a small plate: a treehouse, a houseboat, a caravan, a keeper's cottage. Show the inside: open a "
      + "wall, lift off the roof, or build it as a cutaway.", most_parts: null, set_number: null, tested: false },
  { title: "Robots and mechs", starts_on: "2027-03-01", ends_on: "2027-03-31",
    brief: "A walker, a helper, a giant to stand on a desk. Make it pose: ball joints, clips and hinges at the shoulders, "
      + "hips and knees, and feet that hold it up.", most_parts: null, set_number: null, tested: false },
];

/// What the owner may accept for a month already set, on the Launch board
/// (api/_launch.js): the exact sentence and the brief it would make. Nothing
/// here changes the month; the lead adds the sentence only on the owner's yes.
export const PROPOSALS = [
  {
    id: "it_moves_first_model", month: { starts_on: "2027-01-01", title: "It moves", id: 110 },
    sentence: "A first model counts too: a car whose wheels turn is an entry.",
    brief: `${TOLD} A first model counts too: a car whose wheels turn is an entry.`,
  },
];
