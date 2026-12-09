// Demo catalog of INTAKE §22. Every theme is original and drawn by code (ADR-014).
// Texts are [fr, en, it]. Prices are indicative references for the local simulation only:
// the app always shows the price returned by Google Play (§12.2).

const t = ([fr, en, it]) => ({ fr, en, it });

export const CATEGORIES = [
  ['africa', 'public', ['Afrique', 'Africa', 'Africa'], ['Wax, bogolan, kente et motifs culturels', 'Wax, bogolan, kente and cultural patterns', 'Wax, bogolan, kente e motivi culturali']],
  ['love', 'favorite', ['Amour', 'Love', 'Amore'], ['Cœurs, roses et designs romantiques', 'Hearts, roses and romantic designs', 'Cuori, rose e design romantici']],
  ['gaming', 'sports_esports', ['Gaming', 'Gaming', 'Gaming'], ['Néon, univers futuristes et e-sport', 'Neon, futuristic worlds and e-sports', 'Neon, mondi futuristici ed e-sport']],
  ['kawaii', 'cruelty_free', ['Kawaii', 'Kawaii', 'Kawaii'], ['Animaux mignons et couleurs pastel', 'Cute animals and pastel colors', 'Animali carini e colori pastello']],
  ['anime-inspired', 'auto_awesome', ['Inspiration anime', 'Anime Inspired', 'Ispirazione anime'], ['Illustrations originales inspirées de cette esthétique', 'Original artwork inspired by this aesthetic', 'Illustrazioni originali ispirate a questa estetica']],
  ['football', 'sports_soccer', ['Football', 'Football', 'Calcio'], ['Ballons, stades et couleurs sportives', 'Balls, stadiums and sporty colors', 'Palloni, stadi e colori sportivi']],
  ['nature', 'park', ['Nature', 'Nature', 'Natura'], ['Fleurs, montagnes et paysages', 'Flowers, mountains and landscapes', 'Fiori, montagne e paesaggi']],
  ['minimal', 'crop_square', ['Minimal', 'Minimal', 'Minimal'], ['Designs sobres et élégants', 'Clean and elegant designs', 'Design sobri ed eleganti']],
  ['luxury', 'diamond', ['Luxe', 'Luxury', 'Lusso'], ['Or, argent, marbre et textures raffinées', 'Gold, silver, marble and refined textures', 'Oro, argento, marmo e texture raffinate']],
  ['neon', 'bolt', ['Néon', 'Neon', 'Neon'], ['Effets lumineux et couleurs électriques', 'Glowing effects and electric colors', 'Effetti luminosi e colori elettrici']],
  ['animals', 'pets', ['Animaux', 'Animals', 'Animali'], ['Animaux domestiques et sauvages', 'Pets and wild animals', 'Animali domestici e selvatici']],
  ['seasonal', 'celebration', ['Saisonnier', 'Seasonal', 'Stagionali'], ['Noël, Ramadan, Halloween et Saint-Valentin', 'Christmas, Ramadan, Halloween and Valentine’s Day', 'Natale, Ramadan, Halloween e San Valentino']],
  ['abstract', 'category', ['Abstrait', 'Abstract', 'Astratto'], ['Formes géométriques et illustrations abstraites', 'Geometric shapes and abstract art', 'Forme geometriche e illustrazioni astratte']],
  ['photo', 'photo_camera', ['Photo', 'Photo', 'Foto'], ['Thèmes personnels créés avec tes photos', 'Personal themes made with your photos', 'Temi personali creati con le tue foto']],
].map(([slug, icon, name, description], i) => ({ slug, icon, position: i + 1, name: t(name), description: t(description) }));

/** Theme config builder: keeps each definition short and always schema-valid. */
function config({ bg, keys, text, special, toolbar, effect = 'pop', sound = 'soft-click', spacing }) {
  return {
    schemaVersion: 1,
    background: bg,
    keys,
    ...(special && { specialKeys: special }),
    text,
    ...(spacing && { spacing }),
    ...(toolbar && { toolbar }),
    effects: { press: effect },
    sound: { id: sound, volume: 0.6 },
  };
}
const image = { type: 'image', image: 'background.png' };

// [slug, category, access, rewardEligible, name, description, tags, pattern | null, config]
const THEMES = [
  ['wax-sunrise', 'africa', 'free', false, ['Wax Soleil', 'Wax Sunrise', 'Wax Alba'], ['Cercles wax éclatants aux couleurs du lever du jour.', 'Bold wax circles in sunrise colors.', 'Cerchi wax vivaci nei colori dell’alba.'], ['wax', 'orange', 'colorful'],
    ['wax', ['#F28C28', '#0E7C7B', '#FFD166', '#7A1E48']],
    config({ bg: image, keys: { shape: 'rounded', color: '#1A1A1A', opacity: 0.78 }, text: { color: '#FFFFFF' }, special: { color: '#0E7C7B', textColor: '#FFFFFF' }, toolbar: { background: '#00000059', iconColor: '#FFFFFF' } })],
  ['bogolan-earth', 'africa', 'free', false, ['Bogolan Terre', 'Bogolan Earth', 'Bogolan Terra'], ['Motifs de bogolan tracés sur une terre chaude.', 'Bogolan marks drawn on warm earth tones.', 'Segni bogolan su toni caldi della terra.'], ['bogolan', 'brown', 'earth'],
    ['bogolan', ['#4A2C1D', '#F1E4CC', '#C98B4A']],
    config({ bg: image, keys: { shape: 'square', color: '#F1E4CC', opacity: 0.92 }, text: { color: '#3B2214' }, special: { color: '#C98B4A', textColor: '#FFFFFF' }, sound: 'typewriter' })],
  ['savanna-dusk', 'africa', 'free', false, ['Savane au crépuscule', 'Savanna Dusk', 'Savana al tramonto'], ['Acacias et soleil couchant sur la savane.', 'Acacia trees and a setting sun over the savanna.', 'Acacie e sole al tramonto sulla savana.'], ['savanna', 'sunset', 'tree'],
    ['savanna', ['#FF9E57', '#7B3F8C', '#FFD166', '#2B1830']],
    config({ bg: image, keys: { shape: 'soft', color: '#2B1830', opacity: 0.55 }, text: { color: '#FFF4E6' }, special: { color: '#FF9E57', textColor: '#2B1830' } })],
  ['kente-royal', 'africa', 'premium', true, ['Kente Royal', 'Royal Kente', 'Kente Reale'], ['Tissage kente or, vert et rouge pour un clavier royal.', 'Gold, green and red kente weaving for a regal keyboard.', 'Tessitura kente oro, verde e rosso per una tastiera regale.'], ['kente', 'gold', 'premium'],
    ['kente', ['#1C1C1C', '#F2B705', '#1E8C45', '#C62828']],
    config({ bg: image, keys: { shape: 'rounded', color: '#1C1C1C', opacity: 0.85, border: { color: '#F2B705', width: 1.5 }, shadow: true }, text: { color: '#F2B705' }, special: { color: '#F2B705', textColor: '#1C1C1C' }, sound: 'mechanical' })],
  ['sweet-hearts', 'love', 'free', false, ['Doux cœurs', 'Sweet Hearts', 'Dolci cuori'], ['Une pluie de cœurs roses et framboise.', 'A shower of pink and raspberry hearts.', 'Una pioggia di cuori rosa e lampone.'], ['hearts', 'pink', 'romantic'],
    ['hearts', ['#FFE3EC', '#FF6B8B', '#FF9EB5', '#E63962']],
    config({ bg: image, keys: { shape: 'bubble', color: '#FFFFFF', opacity: 0.9 }, text: { color: '#C2185B' }, special: { color: '#FF6B8B', textColor: '#FFFFFF' }, sound: 'bubble' })],
  ['cherry-kiss', 'love', 'free', false, ['Baiser cerise', 'Cherry Kiss', 'Bacio di ciliegia'], ['Dégradé cerise et touches translucides.', 'Cherry gradient with see-through keys.', 'Sfumatura ciliegia con tasti trasparenti.'], ['gradient', 'red', 'pink'],
    null,
    config({ bg: { type: 'gradient', gradient: { kind: 'linear', colors: ['#B3123E', '#FF5C8A', '#FFB3C7'], angle: 160 } }, keys: { shape: 'pill', color: '#FFFFFF', opacity: 0.22, border: { color: '#FFFFFF', width: 1 } }, text: { color: '#FFFFFF' }, special: { color: '#FFFFFF40', textColor: '#FFFFFF' } })],
  ['rose-velvet', 'love', 'premium', true, ['Rose Velours', 'Velvet Rose', 'Rosa di velluto'], ['Roses profondes sur velours bordeaux.', 'Deep roses on burgundy velvet.', 'Rose profonde su velluto bordeaux.'], ['roses', 'burgundy', 'premium'],
    ['roses', ['#3D0716', '#B0153F', '#E2476B', '#FFD0DC', '#2E7D32']],
    config({ bg: image, keys: { shape: 'soft', color: '#2A0410', opacity: 0.75, shadow: true }, text: { color: '#FFD0DC', font: 'playfair-display' }, special: { color: '#B0153F', textColor: '#FFFFFF' }, sound: 'crystal' })],
  ['pixel-quest', 'gaming', 'free', false, ['Quête Pixel', 'Pixel Quest', 'Missione Pixel'], ['Blocs 8 bits et pièces d’or pour les joueurs rétro.', '8-bit blocks and gold coins for retro gamers.', 'Blocchi a 8 bit e monete d’oro per i gamer retrò.'], ['pixel', 'retro', '8bit'],
    ['pixel', ['#141228', '#FF4F79', '#FFD166', '#2EC4B6', '#6A4CFF']],
    config({ bg: image, keys: { shape: 'square', color: '#24204A', opacity: 0.9, border: { color: '#6A4CFF', width: 2 } }, text: { color: '#FFD166' }, special: { color: '#6A4CFF', textColor: '#FFFFFF' }, sound: 'typewriter' })],
  ['circuit-board', 'gaming', 'free', false, ['Circuit imprimé', 'Circuit Board', 'Circuito stampato'], ['Pistes lumineuses d’une carte électronique.', 'Glowing tracks of a circuit board.', 'Piste luminose di un circuito.'], ['circuit', 'green', 'tech'],
    ['circuit', ['#0B2B26', '#22D3A6', '#7CF5D2']],
    config({ bg: image, keys: { shape: 'rounded', color: '#0F3D35', opacity: 0.85 }, text: { color: '#7CF5D2' }, special: { color: '#22D3A6', textColor: '#0B2B26' } })],
  ['hex-arena', 'gaming', 'free', false, ['Arène Hexa', 'Hex Arena', 'Arena Esagonale'], ['Grille hexagonale bleu électrique façon e-sport.', 'Electric blue hex grid, e-sports style.', 'Griglia esagonale blu elettrico in stile e-sport.'], ['hexagon', 'blue', 'esport'],
    ['hex', ['#0E1A2B', '#2D8CFF', '#FF3D7F']],
    config({ bg: image, keys: { shape: 'outline', color: '#2D8CFF', border: { width: 1.5 } }, text: { color: '#E6F0FF' }, special: { color: '#FF3D7F', textColor: '#FFFFFF' }, effect: 'glow' })],
  ['cyber-arena', 'gaming', 'premium', true, ['Cyber Arène', 'Cyber Arena', 'Cyber Arena'], ['Soleil synthwave et grille néon à l’infini.', 'Synthwave sun and an endless neon grid.', 'Sole synthwave e griglia neon infinita.'], ['synthwave', 'neon', 'premium'],
    ['synthwave', ['#1A0B3D', '#FF3E9A', '#FFD166', '#FF6B6B', '#00E5FF']],
    config({ bg: image, keys: { shape: 'rounded', color: '#1A0B3D', opacity: 0.7, border: { color: '#00E5FF', width: 1.5 } }, text: { color: '#00E5FF', font: 'orbitron' }, special: { color: '#FF3E9A', textColor: '#FFFFFF' }, effect: 'glow', sound: 'retro-8bit' })],
  ['pastel-clouds', 'kawaii', 'free', false, ['Nuages pastel', 'Pastel Clouds', 'Nuvole pastello'], ['Petits nuages souriants dans un ciel tout doux.', 'Smiling little clouds in a soft sky.', 'Nuvolette sorridenti in un cielo delicato.'], ['clouds', 'pastel', 'cute'],
    ['clouds', ['#BDE3FF', '#FFFFFF', '#F3F8FF', '#4A4A68', '#FFB3C7']],
    config({ bg: image, keys: { shape: 'bubble', color: '#FFFFFF', opacity: 0.85 }, text: { color: '#4A4A68', font: 'comfortaa' }, special: { color: '#FFB3C7', textColor: '#4A4A68' }, sound: 'bubble' })],
  ['bubble-tea', 'kawaii', 'free', false, ['Bubble Tea', 'Bubble Tea', 'Bubble Tea'], ['Pois crème et perles de tapioca.', 'Cream polka dots and tapioca pearls.', 'Pois color crema e perle di tapioca.'], ['bubble tea', 'dots', 'cream'],
    ['dots', ['#FFF1DC', '#F6C9A0', '#5B3A29', '#E8B98A']],
    config({ bg: image, keys: { shape: 'pill', color: '#FFFFFF', opacity: 0.9 }, text: { color: '#5B3A29', font: 'comfortaa' }, special: { color: '#E8B98A', textColor: '#5B3A29' }, sound: 'bubble' })],
  ['kawaii-stars', 'kawaii', 'free', false, ['Étoiles kawaii', 'Kawaii Stars', 'Stelle kawaii'], ['Étoiles et cœurs pastel sur fond lavande.', 'Pastel stars and hearts on lavender.', 'Stelle e cuori pastello su lavanda.'], ['stars', 'lavender', 'cute'],
    ['kawaiiStars', ['#E9DDFF', '#FFD166', '#FF9EB5', '#8FD3FF', '#B5F2C9']],
    config({ bg: image, keys: { shape: 'circle', color: '#FFFFFF', opacity: 0.85 }, text: { color: '#6B4BA8', font: 'comfortaa' }, special: { color: '#B79CFF', textColor: '#FFFFFF' } })],
  ['sky-dreams', 'anime-inspired', 'free', false, ['Ciel de rêve', 'Sky Dreams', 'Cielo di sogno'], ['Grands nuages d’été et soleil éclatant.', 'Big summer clouds and a dazzling sun.', 'Grandi nuvole estive e sole abbagliante.'], ['sky', 'clouds', 'blue'],
    ['animeSky', ['#2F80ED', '#9BD1FF', '#FFF6C9', '#FFFFFF']],
    config({ bg: image, keys: { shape: 'soft', color: '#FFFFFF', opacity: 0.3, border: { color: '#FFFFFF', width: 1 }, shadow: true }, text: { color: '#FFFFFF' }, special: { color: '#FFFFFF59', textColor: '#FFFFFF' } })],
  ['sakura-breeze', 'anime-inspired', 'free', false, ['Brise de sakura', 'Sakura Breeze', 'Brezza di sakura'], ['Pétales de cerisier portés par le vent.', 'Cherry blossom petals carried by the wind.', 'Petali di ciliegio portati dal vento.'], ['sakura', 'petals', 'spring'],
    ['sakura', ['#FFE8F0', '#DCEBFF', '#FFB7C9', '#FF9EB5', '#FFFFFF']],
    config({ bg: image, keys: { shape: 'rounded', color: '#FFFFFF', opacity: 0.8 }, text: { color: '#B0405F' }, special: { color: '#FFB7C9', textColor: '#FFFFFF' } })],
  ['sakura-twilight', 'anime-inspired', 'premium', true, ['Sakura au crépuscule', 'Sakura Twilight', 'Sakura al crepuscolo'], ['Lune pâle, branche de cerisier et ciel violet.', 'Pale moon, cherry branch and a violet sky.', 'Luna pallida, ramo di ciliegio e cielo viola.'], ['sakura', 'moon', 'premium'],
    ['sakuraNight', ['#1B1446', '#C04B85', '#FFF2D6', '#3A2340', '#FFB7C9', '#FF8FB1']],
    config({ bg: image, keys: { shape: 'rounded', color: '#1B1446', opacity: 0.55, border: { color: '#FFB7C9', width: 1 } }, text: { color: '#FFE3EC', font: 'playfair-display' }, special: { color: '#C04B85', textColor: '#FFFFFF' }, sound: 'crystal' })],
  ['pitch-day', 'football', 'free', false, ['Jour de match', 'Match Day', 'Giorno di partita'], ['Pelouse rayée et lignes du terrain.', 'Striped turf and pitch lines.', 'Prato a strisce e linee del campo.'], ['pitch', 'green', 'sport'],
    ['pitch', ['#2E8B3D', '#34A046', '#FFFFFF']],
    config({ bg: image, keys: { shape: 'rounded', color: '#FFFFFF', opacity: 0.88 }, text: { color: '#1E5E2A' }, special: { color: '#1E5E2A', textColor: '#FFFFFF' } })],
  ['match-ball', 'football', 'free', false, ['Ballon rond', 'Match Ball', 'Pallone'], ['Ballons de football sur fond bleu nuit.', 'Footballs on a navy background.', 'Palloni da calcio su fondo blu notte.'], ['ball', 'navy', 'sport'],
    ['balls', ['#0F4C81', '#FFFFFF', '#14243B']],
    config({ bg: image, keys: { shape: 'square', color: '#FFFFFF', opacity: 0.92 }, text: { color: '#0F4C81' }, special: { color: '#FFD166', textColor: '#14243B' } })],
  ['stadium-lights', 'football', 'free', false, ['Lumières du stade', 'Stadium Lights', 'Luci dello stadio'], ['Projecteurs et tribunes un soir de finale.', 'Floodlights and stands on final night.', 'Riflettori e tribune la sera della finale.'], ['stadium', 'night', 'lights'],
    ['stadium', ['#0A1630', '#1E3A6E', '#FFFFFF', '#0C1326', '#FF6B6B', '#FFD166', '#2563EB', '#FFFFFF']],
    config({ bg: image, keys: { shape: 'soft', color: '#FFFFFF', opacity: 0.14, border: { color: '#FFFFFF', width: 0.8 } }, text: { color: '#FFFFFF' }, special: { color: '#2563EB', textColor: '#FFFFFF' } })],
  ['mountain-mist', 'nature', 'free', false, ['Brume des montagnes', 'Mountain Mist', 'Nebbia di montagna'], ['Crêtes bleutées sous un ciel abricot.', 'Blue ridges under an apricot sky.', 'Creste azzurre sotto un cielo albicocca.'], ['mountains', 'landscape', 'calm'],
    ['mountains', ['#FDE2C8', '#F7B48A', '#8C9DB5', '#5F7391', '#3E5170', '#263652']],
    config({ bg: image, keys: { shape: 'rounded', color: '#263652', opacity: 0.7 }, text: { color: '#FFFFFF' }, special: { color: '#F7B48A', textColor: '#263652' } })],
  ['wild-flowers', 'nature', 'free', false, ['Fleurs des champs', 'Wild Flowers', 'Fiori di campo'], ['Un pré fleuri, frais et joyeux.', 'A fresh and joyful flower meadow.', 'Un prato fiorito, fresco e allegro.'], ['flowers', 'spring', 'green'],
    ['flowers', ['#E8F5E1', '#FF8FAB', '#FFD166', '#9B8CFF', '#FF9F1C']],
    config({ bg: image, keys: { shape: 'rounded', color: '#FFFFFF', opacity: 0.85 }, text: { color: '#2F5D3A' }, special: { color: '#7BC67E', textColor: '#FFFFFF' } })],
  ['tropical-leaves', 'nature', 'free', false, ['Feuilles tropicales', 'Tropical Leaves', 'Foglie tropicali'], ['Grandes feuilles d’une forêt luxuriante.', 'Large leaves from a lush forest.', 'Grandi foglie di una foresta rigogliosa.'], ['leaves', 'jungle', 'green'],
    ['leaves', ['#0D3B2E', '#1F7A54', '#2FA36B', '#146B4A', '#0D3B2E']],
    config({ bg: image, keys: { shape: 'soft', color: '#0D3B2E', opacity: 0.7 }, text: { color: '#D8F5E6' }, special: { color: '#2FA36B', textColor: '#FFFFFF' }, sound: 'wood-block' })],
  ['pure-white', 'minimal', 'free', false, ['Blanc pur', 'Pure White', 'Bianco puro'], ['Clair, net et lumineux.', 'Light, crisp and bright.', 'Chiaro, nitido e luminoso.'], ['white', 'clean', 'light'],
    null,
    config({ bg: { type: 'color', color: '#F5F7FA' }, keys: { shape: 'rounded', color: '#FFFFFF', shadow: true }, text: { color: '#14243B' }, special: { color: '#E3E8EF', textColor: '#14243B' } })],
  ['graphite', 'minimal', 'free', false, ['Graphite', 'Graphite', 'Grafite'], ['Gris anthracite sobre, idéal la nuit.', 'Understated charcoal grey, great at night.', 'Grigio antracite sobrio, ideale di notte.'], ['dark', 'grey', 'night'],
    null,
    config({ bg: { type: 'color', color: '#1E2228' }, keys: { shape: 'square', color: '#2C313A' }, text: { color: '#E6E9EE' }, special: { color: '#3A404B', textColor: '#E6E9EE' } })],
  ['thin-lines', 'minimal', 'free', false, ['Lignes fines', 'Thin Lines', 'Linee sottili'], ['Papier crème et fines diagonales.', 'Cream paper and fine diagonals.', 'Carta color crema e sottili diagonali.'], ['lines', 'paper', 'cream'],
    ['lines', ['#F2EFEA', '#14243B']],
    config({ bg: image, keys: { shape: 'underline', color: '#14243B' }, text: { color: '#14243B' }, special: { color: '#14243B', textColor: '#14243B' }, effect: 'ripple' })],
  ['champagne', 'luxury', 'free', false, ['Champagne', 'Champagne', 'Champagne'], ['Bulles dorées et reflets nacrés.', 'Golden bubbles and pearly reflections.', 'Bollicine dorate e riflessi perlati.'], ['gold', 'bubbles', 'elegant'],
    ['bubbles', ['#F7E7CE', '#E6C79C', '#FFFFFF', '#C9A46A']],
    config({ bg: image, keys: { shape: 'pill', color: '#FFFFFF', opacity: 0.55 }, text: { color: '#6B4F2A' }, special: { color: '#C9A46A', textColor: '#FFFFFF' }, sound: 'crystal' })],
  ['imperial-gold', 'luxury', 'premium', false, ['Or impérial', 'Imperial Gold', 'Oro imperiale'], ['Éventails Art déco dorés sur noir profond.', 'Golden Art Deco fans on deep black.', 'Ventagli Art Déco dorati su nero profondo.'], ['gold', 'art deco', 'premium'],
    ['artDeco', ['#0E0E0E', '#D4AF37', '#8C6D1F']],
    config({ bg: image, keys: { shape: 'rounded', color: '#151515', opacity: 0.92, border: { color: '#D4AF37', width: 1 }, shadow: true }, text: { color: '#D4AF37', font: 'playfair-display' }, special: { color: '#D4AF37', textColor: '#0E0E0E' }, sound: 'mechanical' })],
  ['black-marble', 'luxury', 'premium', true, ['Marbre noir', 'Black Marble', 'Marmo nero'], ['Marbre noir veiné de blanc et d’or.', 'Black marble veined with white and gold.', 'Marmo nero venato di bianco e oro.'], ['marble', 'black', 'premium'],
    ['marble', ['#121212', '#E8E8E8', '#B8B8B8', '#D4AF37']],
    config({ bg: image, keys: { shape: 'soft', color: '#000000', opacity: 0.55, border: { color: '#FFFFFF33', width: 1 } }, text: { color: '#FFFFFF', font: 'playfair-display' }, special: { color: '#D4AF37', textColor: '#121212' }, sound: 'crystal' })],
  ['neon-night', 'neon', 'free', false, ['Nuit néon', 'Neon Night', 'Notte al neon'], ['Traits lumineux rose, cyan et vert acide.', 'Glowing pink, cyan and acid green strokes.', 'Tratti luminosi rosa, ciano e verde acido.'], ['neon', 'night', 'glow'],
    ['neonStrokes', ['#07070D', '#FF2E97', '#00E5FF', '#B8FF3D']],
    config({ bg: image, keys: { shape: 'outline', color: '#00E5FF', border: { width: 1.5 } }, text: { color: '#FFFFFF' }, special: { color: '#FF2E97', textColor: '#FFFFFF' }, effect: 'glow' })],
  ['electric-wave', 'neon', 'free', false, ['Onde électrique', 'Electric Wave', 'Onda elettrica'], ['Ondes néon qui vibrent sur fond violet nuit.', 'Neon waves vibrating on a night violet.', 'Onde neon che vibrano su un viola notte.'], ['waves', 'violet', 'neon'],
    ['neonWaves', ['#0A0620', '#7C4DFF', '#00E5FF', '#FF2E97']],
    config({ bg: image, keys: { shape: 'rounded', color: '#0A0620', opacity: 0.6, border: { color: '#7C4DFF', width: 1.5 } }, text: { color: '#E0D7FF' }, special: { color: '#7C4DFF', textColor: '#FFFFFF' }, effect: 'glow' })],
  ['neon-pulse', 'neon', 'premium', true, ['Pulsation néon', 'Neon Pulse', 'Impulso neon'], ['Anneaux néon qui battent au rythme de ta frappe.', 'Neon rings pulsing to your typing.', 'Anelli neon che pulsano mentre scrivi.'], ['neon', 'rings', 'premium'],
    ['neonRings', ['#05010F', '#FF2E97', '#00FFC6', '#FFE600']],
    config({ bg: image, keys: { shape: 'circle', color: '#05010F', opacity: 0.7, border: { color: '#00FFC6', width: 1.5 } }, text: { color: '#00FFC6', font: 'orbitron' }, special: { color: '#FF2E97', textColor: '#FFFFFF' }, effect: 'glow', sound: 'retro-8bit' })],
  ['paw-prints', 'animals', 'free', false, ['Petites pattes', 'Paw Prints', 'Impronte di zampe'], ['Empreintes de chats et de chiens tout douces.', 'Soft cat and dog paw prints.', 'Morbide impronte di gatti e cani.'], ['paws', 'cat', 'dog'],
    ['paws', ['#FFF4E0', '#E8A87C', '#C38D9E', '#85CDCA']],
    config({ bg: image, keys: { shape: 'rounded', color: '#FFFFFF', opacity: 0.85 }, text: { color: '#7A4E2D', font: 'comfortaa' }, special: { color: '#E8A87C', textColor: '#FFFFFF' } })],
  ['wild-spots', 'animals', 'free', false, ['Taches sauvages', 'Wild Spots', 'Macchie selvagge'], ['Pelage tacheté inspiré du léopard.', 'Spotted coat inspired by the leopard.', 'Manto maculato ispirato al leopardo.'], ['leopard', 'spots', 'wild'],
    ['spots', ['#E3B26B', '#3B2A1A', '#8A5A2B']],
    config({ bg: image, keys: { shape: 'soft', color: '#3B2A1A', opacity: 0.78 }, text: { color: '#F7E3C3' }, special: { color: '#8A5A2B', textColor: '#FFFFFF' } })],
  ['snowy-day', 'seasonal', 'free', false, ['Jour de neige', 'Snowy Day', 'Giornata di neve'], ['Flocons légers sur un ciel d’hiver.', 'Light snowflakes on a winter sky.', 'Fiocchi leggeri in un cielo d’inverno.'], ['snow', 'winter', 'blue'],
    ['snow', ['#DCEEFF', '#9CC9F5', '#FFFFFF']],
    config({ bg: image, keys: { shape: 'rounded', color: '#FFFFFF', opacity: 0.75 }, text: { color: '#1F4E8C' }, special: { color: '#9CC9F5', textColor: '#1F4E8C' } })],
  ['christmas-night', 'seasonal', 'premium', false, ['Nuit de Noël', 'Christmas Night', 'Notte di Natale'], ['Sapins étoilés et flocons pour les fêtes.', 'Starry trees and snowflakes for the holidays.', 'Abeti stellati e fiocchi per le feste.'], ['christmas', 'winter', 'premium'],
    ['christmas', ['#0F3B2A', '#1A1F3A', '#1E7A46', '#6B3E1E', '#FFD166', '#FFFFFF']],
    config({ bg: image, keys: { shape: 'rounded', color: '#B3202C', opacity: 0.9, shadow: true }, text: { color: '#FFFFFF' }, special: { color: '#1E7A46', textColor: '#FFD166' }, sound: 'crystal' })],
  ['ramadan-lanterns', 'seasonal', 'premium', false, ['Lanternes du Ramadan', 'Ramadan Lanterns', 'Lanterne del Ramadan'], ['Croissant de lune et lanternes dorées.', 'Crescent moon and golden lanterns.', 'Luna crescente e lanterne dorate.'], ['ramadan', 'moon', 'premium'],
    ['ramadan', ['#0B1B3F', '#1F2F6B', '#F2C14E', '#1B2A55', '#FFB347']],
    config({ bg: image, keys: { shape: 'soft', color: '#0B1B3F', opacity: 0.7, border: { color: '#F2C14E', width: 1 } }, text: { color: '#F2C14E', font: 'playfair-display' }, special: { color: '#F2C14E', textColor: '#0B1B3F' } })],
  ['halloween-party', 'seasonal', 'premium', false, ['Fête d’Halloween', 'Halloween Party', 'Festa di Halloween'], ['Citrouilles, chauves-souris et pleine lune.', 'Pumpkins, bats and a full moon.', 'Zucche, pipistrelli e luna piena.'], ['halloween', 'pumpkin', 'premium'],
    ['halloween', ['#1A0B2E', '#3D1A5B', '#FFE8A3', '#0D0614', '#FF7A00', '#FFB347', '#3E7C2B']],
    config({ bg: image, keys: { shape: 'rounded', color: '#0D0614', opacity: 0.75 }, text: { color: '#FF9A2E', font: 'pacifico' }, special: { color: '#FF7A00', textColor: '#1A0B2E' } })],
  ['memphis-party', 'abstract', 'free', false, ['Fête Memphis', 'Memphis Party', 'Festa Memphis'], ['Formes pop, zigzags et confettis graphiques.', 'Pop shapes, squiggles and graphic confetti.', 'Forme pop, zigzag e coriandoli grafici.'], ['memphis', 'pop', 'shapes'],
    ['memphis', ['#FFF8E7', '#FF6B6B', '#2563EB', '#FFD166', '#00BFA6', '#14243B']],
    config({ bg: image, keys: { shape: 'square', color: '#FFFFFF', opacity: 0.95, border: { color: '#14243B', width: 2 } }, text: { color: '#14243B' }, special: { color: '#FFD166', textColor: '#14243B' } })],
  ['fluid-waves', 'abstract', 'free', false, ['Vagues fluides', 'Fluid Waves', 'Onde fluide'], ['Vagues superposées aux couleurs Keyzavia.', 'Layered waves in Keyzavia colors.', 'Onde sovrapposte nei colori Keyzavia.'], ['waves', 'blue', 'mint'],
    ['fluid', ['#2563EB', '#3B82F6', '#00BFA6', '#6EE7B7', '#A78BFA']],
    config({ bg: image, keys: { shape: 'pill', color: '#FFFFFF', opacity: 0.25 }, text: { color: '#FFFFFF' }, special: { color: '#14243B66', textColor: '#FFFFFF' } })],
];

export const DEFAULT_THEME_SLUG = 'pure-white';

/** Free themes bundled in the app, so that the first theme can be chosen offline (ADR-023). */
export const STARTER_THEMES = ['pure-white', 'graphite', 'fluid-waves', 'sakura-breeze', 'mountain-mist', 'cherry-kiss'];

export const THEMES_DATA = THEMES.map(([slug, category, access, rewardEligible, name, description, tags, pattern, cfg]) => ({
  slug, category, access, rewardEligible, name: t(name), description: t(description), tags, pattern, config: cfg,
}));

// Fonts: `inter` ships inside the app; the others are downloaded on demand (OFL, unmodified files).
export const FONTS = [
  { slug: 'inter', family: 'Inter', access: 'free', file: null, license: 'OFL-1.1', bundled: true, sample: 'Keyzavia' },
  { slug: 'comfortaa', family: 'Comfortaa', access: 'free', file: 'Comfortaa-Variable.ttf', license: 'OFL-1.1', sample: 'Keyzavia' },
  { slug: 'orbitron', family: 'Orbitron', access: 'premium', file: 'Orbitron-Variable.ttf', license: 'OFL-1.1', sample: 'KEYZAVIA' },
  { slug: 'playfair-display', family: 'Playfair Display', access: 'premium', file: 'PlayfairDisplay-Variable.ttf', license: 'OFL-1.1', sample: 'Keyzavia' },
  { slug: 'pacifico', family: 'Pacifico', access: 'premium', file: 'Pacifico-Regular.ttf', license: 'OFL-1.1', sample: 'Keyzavia' },
];

// Key sounds, synthesized by `sounds.mjs` (H6: three free sounds).
export const SOUNDS = [
  ['soft-click', 'free', ['Clic doux', 'Soft click', 'Clic morbido']],
  ['typewriter', 'free', ['Machine à écrire', 'Typewriter', 'Macchina da scrivere']],
  ['bubble', 'free', ['Bulle', 'Bubble', 'Bolla']],
  ['mechanical', 'premium', ['Mécanique', 'Mechanical', 'Meccanico']],
  ['crystal', 'premium', ['Cristal', 'Crystal', 'Cristallo']],
  ['retro-8bit', 'premium', ['Rétro 8 bits', 'Retro 8-bit', 'Retrò 8 bit']],
  ['wood-block', 'premium', ['Bloc de bois', 'Wood block', 'Blocco di legno']],
].map(([slug, access, name]) => ({ slug, access, name: t(name) }));

export const STICKER_PACKS = [
  { slug: 'keyzavia-moods', access: 'free', name: t(['Humeurs Keyzavia', 'Keyzavia Moods', 'Umori Keyzavia']), description: t(['30 petites bouilles pour dire ce que tu ressens.', '30 little faces to say how you feel.', '30 faccine per dire come ti senti.']) },
  { slug: 'hello-words', access: 'premium', name: t(['Mots doux', 'Hello Words', 'Parole gentili']), description: t(['30 bulles en français, anglais et italien.', '30 speech bubbles in French, English and Italian.', '30 fumetti in francese, inglese e italiano.']) },
];

const premium = THEMES_DATA.filter((th) => th.access === 'premium').map((th) => th.slug);

// [productId, type, kind, name, items, referencePriceMicros]
export const PRODUCTS = [
  ['kz_plus', 'subscription', 'plus', ['Keyzavia Plus', 'Keyzavia Plus', 'Keyzavia Plus'], [], 2990000],
  ['kz_remove_ads', 'one_time', 'remove_ads', ['Suppression des publicités', 'Remove ads', 'Rimozione della pubblicità'], [], 5990000],
  ...premium.map((slug) => {
    const th = THEMES_DATA.find((x) => x.slug === slug);
    return [`kz_theme_${slug.replaceAll('-', '_')}`, 'one_time', 'content', [th.name.fr, th.name.en, th.name.it], [['theme', slug]], 1490000];
  }),
  ['kz_pack_electric', 'one_time', 'content', ['Pack Électrique (5 thèmes)', 'Electric Pack (5 themes)', 'Pack Elettrico (5 temi)'], ['cyber-arena', 'neon-pulse', 'sakura-twilight', 'kente-royal', 'rose-velvet'].map((s) => ['theme', s]), 2990000],
  ['kz_pack_luxe', 'one_time', 'content', ['Pack Luxe (3 thèmes)', 'Luxe Pack (3 themes)', 'Pack Lusso (3 temi)'], ['imperial-gold', 'black-marble', 'rose-velvet'].map((s) => ['theme', s]), 1990000],
  ['kz_pack_holidays', 'one_time', 'content', ['Pack Fêtes (3 thèmes)', 'Holiday Pack (3 themes)', 'Pack Feste (3 temi)'], ['christmas-night', 'ramadan-lanterns', 'halloween-party'].map((s) => ['theme', s]), 2990000],
  ['kz_stickers_hello_words', 'one_time', 'content', ['Stickers Mots doux', 'Hello Words stickers', 'Sticker Parole gentili'], [['sticker_pack', 'hello-words']], 990000],
].map(([productId, type, kind, name, items, referencePriceMicros]) => ({ productId, type, kind, name: t(name), items, referencePriceMicros }));

export const COLLECTIONS = [
  { slug: 'staff-picks', kind: 'featured', name: t(['Coups de cœur', 'Staff picks', 'Scelti per te']), items: ['wax-sunrise', 'neon-night', 'sakura-breeze', 'pastel-clouds', 'imperial-gold', 'mountain-mist'] },
  { slug: 'holidays', kind: 'seasonal', name: t(['Les fêtes', 'Holidays', 'Le feste']), items: ['christmas-night', 'snowy-day', 'ramadan-lanterns', 'halloween-party', 'sweet-hearts'], startsAt: '2026-12-01', endsAt: '2027-01-15' },
  { slug: 'african-colors', kind: 'editorial', name: t(['Couleurs d’Afrique', 'African colors', 'Colori d’Africa']), items: ['wax-sunrise', 'bogolan-earth', 'savanna-dusk', 'kente-royal'] },
];

export const NOTIFICATIONS = [
  { slug: 'holiday-themes', audience: 'all', title: t(['Les thèmes de fêtes sont là', 'Holiday themes are here', 'Arrivano i temi delle feste']), body: t(['Découvre Nuit de Noël, Lanternes du Ramadan et bien d’autres.', 'Discover Christmas Night, Ramadan Lanterns and more.', 'Scopri Notte di Natale, Lanterne del Ramadan e molto altro.']), link: '/explore?collection=holidays' },
  { slug: 'new-fonts', audience: 'free', title: t(['Nouvelles polices', 'New fonts', 'Nuovi font']), body: t(['Comfortaa est gratuite : essaie-la sur ton clavier.', 'Comfortaa is free: try it on your keyboard.', 'Comfortaa è gratuito: provalo sulla tua tastiera.']), link: '/fonts' },
];

// Remote configuration (§15.6). Public keys are readable by the app; the others by admins only.
export const APP_SETTINGS = [
  ['ads', true, { banner: true, native: true, rewarded: true, interstitial: true, interstitialMinIntervalSeconds: 240 }],
  ['rewards', true, { durationHours: 24, dailyLimit: 3 }],
  ['free_limits', true, { customThemes: 3, gradientColors: 2, keyShapes: ['rounded', 'square', 'pill'], advancedEffects: false, freeSounds: 3 }],
  ['min_app_version', true, { android: '1.0.0' }],
  ['maintenance', true, { enabled: false, message: { fr: '', en: '', it: '' } }],
  ['notifications', true, { newContent: true, checkIntervalHours: 12 }],
  ['default_theme', true, { slug: DEFAULT_THEME_SLUG }],
];
