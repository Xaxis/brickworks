-- January 2027's monthly challenge opened to a first model (challengecycle,
-- 2026-12-25; docs/CHALLENGES.md). Data only: one row, guarded.
--
-- The owner's year of themes (challenge_year.sql challenge_plan) set
-- January as It moves, told from 1 December with this brief: "A crane that
-- lifts, a drawbridge that drops, a car whose wheels turn. Build it to move
-- with hinges, turntables, pins and axles, and show it moving with Play."
-- Nobody has ever entered a monthly challenge, and that brief asks a first
-- model for hinges, turntables and Play. This keeps its title and its days,
-- says a small car on four wheels counts, and gives it one rule the site
-- checks: at most 150 parts. Its two groups are every challenge's (built by
-- hand, built with the assistant). Its words in German, French and Spanish
-- come with it, as challenge_words.sql gives them.
--
-- The same words are api/_prompt_plan.js MONTHS[0], which
-- tools/challenges/plan_set.py --dry-run compares with the live row; that
-- script never changes a row, so this file is the one change, and applying
-- it is the lead's choice. It changes challenge 110 only while it is still
-- exactly as told: its title, days and brief, no rule, no words, not ended,
-- not opened and with no entry. On any other row, once it has opened, and
-- applied again, it changes nothing. No column, function or grant is
-- touched.
--
--   node tools/apply_sql.mjs supabase/challenge_january.sql --dry --try=tools/challenge_january_try.sql --table=challenges
--
-- Left as it is: the first post of It moves' thread in Talk, if talk_ensure
-- made one (it quotes the brief as it was told).

update public.challenges c
   set brief = $brief$Something with a part that moves: a door on its hinge, a car on its wheels, a windmill that turns, a crane that lifts, a drawbridge that drops. A first model can enter: a small car on four wheels counts. At most 150 parts, so a model made in ten minutes stands beside one made in a week. Say what moves in its description, or show it with Play.$brief$,
       most_parts = 150,
       words = $words${
  "de": {"title": "Es bewegt sich",
         "brief": "Etwas mit einem Teil, das sich bewegt: eine Tür an ihrem Scharnier, ein Auto auf seinen Rädern, eine Windmühle, die sich dreht, ein Kran, der hebt, eine Zugbrücke, die sich senkt. Auch ein erstes Modell kann mitmachen: Ein kleines Auto auf vier Rädern zählt. Höchstens 150 Teile, damit ein Modell aus zehn Minuten neben einem aus einer Woche steht. Sag in der Beschreibung, was sich bewegt, oder zeig es mit Abspielen."},
  "fr": {"title": "Ça bouge",
         "brief": "Quelque chose avec une pièce qui bouge : une porte sur sa charnière, une voiture sur ses roues, un moulin qui tourne, une grue qui soulève, un pont-levis qui s’abaisse. Un premier modèle peut participer : une petite voiture sur quatre roues compte. 150 pièces au plus, pour qu’un modèle fait en dix minutes se tienne à côté d’un modèle fait en une semaine. Dites ce qui bouge dans sa description, ou montrez-le avec Lire."},
  "es": {"title": "Se mueve",
         "brief": "Algo con una pieza que se mueve: una puerta en su bisagra, un coche sobre sus ruedas, un molino que gira, una grúa que levanta, un puente levadizo que baja. Un primer modelo puede participar: un cochecito de cuatro ruedas cuenta. Como mucho 150 piezas, para que un modelo hecho en diez minutos esté junto a uno hecho en una semana. Di en su descripción qué se mueve, o muéstralo con Reproducir."}
}$words$::jsonb
 where c.id = 110 and c.kind = 'month' and not c.test and c.title = 'It moves'
   and c.starts_on = date '2027-01-01' and c.ends_on = date '2027-01-31'
   and c.brief = $told$A crane that lifts, a drawbridge that drops, a car whose wheels turn. Build it to move with hinges, turntables, pins and axles, and show it moving with Play.$told$
   and c.most_parts is null and c.set_number is null and not c.tested and c.words is null
   and c.ended_at is null and public.challenge_today() < c.starts_on
   and not exists (select 1 from public.challenge_entries e where e.challenge = c.id);
