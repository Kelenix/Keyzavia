/// Lower case without accents, so that a search for "ete" finds "Été" (themes, emojis).
String foldText(String text) =>
    text.toLowerCase().split('').map((char) => _accents[char] ?? char).join().trim();

const _accents = {
  'à': 'a', 'â': 'a', 'ä': 'a', 'á': 'a', 'ç': 'c', 'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e', //
  'î': 'i', 'ï': 'i', 'í': 'i', 'ì': 'i', 'ô': 'o', 'ö': 'o', 'ó': 'o', 'ò': 'o', 'ù': 'u', //
  'û': 'u', 'ü': 'u', 'ú': 'u', 'ÿ': 'y', 'œ': 'oe', 'æ': 'ae', '-': ' ', '_': ' ', '’': "'",
};
