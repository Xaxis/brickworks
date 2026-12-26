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
//           the back left, level the plates above the plate's top
//   under   what hangs under the plate, by LDraw position: [part, colour,
//           x, y, z, matrix] (a chassis' wheels, placed as LDraw's own
//           car.ldr places them)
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
];

/// The month the weeks run beside, as the owner's year of themes set it:
/// challenge 110, It moves, told since 1 December. The plan keeps it as it
/// is, so plan_set.py holds it with nothing to change. Its two groups are
/// every challenge's: built by hand, and built with the assistant.
const TOLD = "A crane that lifts, a drawbridge that drops, a car whose wheels turn. Build it to move with hinges, turntables, "
  + "pins and axles, and show it moving with Play.";
export const MONTHS = [
  { title: "It moves", starts_on: "2027-01-01", ends_on: "2027-01-31", brief: TOLD, most_parts: null, set_number: null, tested: false },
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
