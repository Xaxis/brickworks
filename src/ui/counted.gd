## A count and what it counts, as a person says them: "1 colour", "3 colours".
##
## walk256 (S3): the bin said "A dot marks the 1 colours 3648a comes in". A
## count put in front of a plural is wrong once in every count that can be
## one: the colours a part comes in, the pieces and lots of a model, the
## constructions a search finds.
##
## Said through Language.count, the one way to say a count: "%d colour" and
## "%d colours" are whole English, each a form of one entry in a language's
## file, which draws its own form for the count (French says "0 couleur").
class_name Counted
extends RefCounted

## The English for many of each word said here without it, written out:
## never a word with an "s" put on (tools/plural_check.py). A word given
## with no plural that is not here is a fault in the code, said as an error.
const MANY: Dictionary = {
	"byte": "bytes", "change": "changes", "colour": "colours", "connector": "connectors", "edge": "edges",
	"element": "elements", "kind": "kinds", "loose lot": "loose lots", "loose part": "loose parts",
	"lot": "lots", "pair": "pairs", "palette": "palettes", "part": "parts", "piece": "pieces", "place": "places",
	"plate": "plates", "rare lot": "rare lots", "set": "sets", "spare": "spares", "step": "steps", "sticker": "stickers",
	"stud": "studs", "sub-model": "sub-models", "triangle": "triangles",
	"LDraw line": "LDraw lines",
	"worked construction": "worked constructions",
	# A picture's elements (MosaicArt.kind_of).
	"joining plate": "joining plates", "16 × 16 panel": "16 × 16 panels", "star": "stars",
	"round tile": "round tiles", "large star": "large stars", "square tile": "square tiles",
	"quarter circle": "quarter circles", "round plate": "round plates",
	"cheese slope": "cheese slopes", "larger tile": "larger tiles", "relief plate": "relief plates"}


## [param count] and [param one], or [param many] (MANY's, if not given) for
## any other count.
static func of(count: int, one: String, many: String = "") -> String:
	return Language.count(count, "%d " + one, "%d " + _many(one, many)) % count


## The same with its thousands grouped as the interface writes a count,
## "1,152 round tiles": for what runs to thousands, a picture's parts. Brick
## Art said "1 stars" and "1 16 × 16 panels" (mosaic3, 2026-11-08).
static func grouped(count: int, one: String, many: String = "") -> String:
	return Language.count(count, "%s " + one, "%s " + _many(one, many)) % Working.comma(count)


static func _many(one: String, many: String) -> String:
	if not many.is_empty():
		return many
	if not MANY.has(one):
		push_error("Counted: no plural written out for \"%s\" (Counted.MANY)" % one)
		return one
	return str(MANY[one])
