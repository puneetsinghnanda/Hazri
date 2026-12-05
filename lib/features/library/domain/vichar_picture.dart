import 'library_entry.dart';

/// The picture beside an entry in the library (design 122, option 1,
/// owner 2026-11-09; docs/vichar-content.md Library).
///
/// Five pictures, bundled in `assets/vichar/`, shared by the kind of day an
/// entry is about rather than drawn for each one: the app fetches no photo,
/// because PRD §8 lists no photo host. Keyed on [LibraryEntry.label], the
/// kind of day as the source writes it.
enum VicharPicture {
  /// Harmandir Sahib at dawn: the default, and the Gurdwaras tile.
  dawn,

  /// Harmandir Sahib under the moon: Masya, Puranmashi, Sangrand.
  night,

  /// Sri Guru Granth Sahib Ji in the palki: the Gurgaddi of the Granth, and
  /// the Guru Sahibans tile.
  palki,

  /// A Guru's figure with light where the face would be (CLAUDE.md rule 3):
  /// Prakash Purab, Joti Jot and the other Gurgaddi days.
  guruLight,

  /// A Shaheed Singh: Shaheedi and the days in history.
  shaheed;

  String get asset => 'assets/vichar/${switch (this) {
        dawn => 'dawn',
        night => 'night',
        palki => 'palki',
        guruLight => 'guru-light',
        shaheed => 'shaheed',
      }}.jpg';
}

/// The picture an entry's card shows: its own story picture when it has one
/// (owner, 2026-11-30), else the one for its kind of day.
String vicharPictureAssetFor(LibraryEntry e) {
  final own = storyPictures[e.id];
  return own != null ? 'assets/vichar/stories/$own.jpg' : vicharPictureFor(e).asset;
}

/// Story (its slug) to picture (`assets/vichar/stories/<name>.jpg`), the
/// owner's pictures of 2026-11-30, built by tools/vichar/build_story_pictures.py.
/// The website reads the same list from tools/vichar/story_pictures.json, and
/// test/features/vichar_picture_test.dart holds the two equal.
/// A Guru is shown only with light where the face would be (CLAUDE.md rule 3).
/// A story not here keeps the picture for its kind of day; since 2026-11-30
/// every story has its own, so that is only for a story added later.
const storyPictures = <String, String>{
  // The Gurus.
  'prakash-purab-guru-nanak-dev-ji': 'guru-nanak-dev-ji',
  'joti-jot-purab-guru-nanak-dev-ji': 'guru-nanak-dev-ji',
  'kandh-sahib-batala-guru-nanak-marriage': 'guru-nanak-dev-ji',
  'chola-sahib-jor-mela-dera-baba-nanak': 'guru-nanak-dev-ji',
  'prakash-purab-guru-angad-dev-ji': 'guru-angad-dev-ji',
  'gurgaddi-purab-guru-angad-dev-ji': 'guru-angad-dev-ji',
  'joti-jot-purab-guru-angad-dev-ji': 'guru-angad-dev-ji',
  'prakash-purab-guru-amar-das-ji': 'guru-amar-das-ji',
  'gurgaddi-purab-guru-amar-das-ji': 'guru-amar-das-ji',
  'joti-jot-purab-guru-amar-das-ji': 'guru-amar-das-ji',
  'prakash-purab-guru-ram-das-ji': 'guru-ram-das-ji',
  'gurgaddi-purab-guru-ram-das-ji': 'guru-ram-das-ji',
  'joti-jot-purab-guru-ram-das-ji': 'guru-ram-das-ji',
  'prakash-purab-guru-arjan-dev-ji': 'guru-arjun-dev-ji',
  'gurgaddi-purab-guru-arjan-dev-ji': 'guru-arjun-dev-ji',
  'shaheedi-purab-guru-arjan-dev-ji': 'guru-arjun-dev-ji',
  'sampuranta-divas-guru-granth-sahib-ji': 'guru-arjun-dev-ji',
  'prakash-purab-guru-hargobind-sahib-ji': 'guru-hargobind-ji',
  'gurgaddi-purab-guru-hargobind-sahib-ji': 'guru-hargobind-ji',
  'joti-jot-purab-guru-hargobind-sahib-ji': 'guru-hargobind-ji',
  'miri-piri-divas': 'guru-hargobind-ji',
  'gurgaddi-purab-guru-har-rai-sahib-ji': 'guru-har-rai-ji',
  'joti-jot-purab-guru-har-rai-sahib-ji': 'guru-har-rai-ji',
  'prakash-purab-guru-harkrishan-sahib-ji': 'guru-harkrishan-ji',
  'gurgaddi-purab-guru-harkrishan-sahib-ji': 'guru-harkrishan-ji',
  'joti-jot-purab-guru-harkrishan-sahib-ji': 'guru-harkrishan-ji',
  'prakash-purab-guru-tegh-bahadur-ji': 'guru-tegh-bahadur-ji',
  'gurgaddi-purab-guru-tegh-bahadur-ji': 'guru-tegh-bahadur-ji',
  'shaheedi-purab-guru-tegh-bahadur-ji': 'guru-tegh-bahadur-ji',
  'baba-bakala-rakhar-puniya-jor-mela': 'guru-tegh-bahadur-ji',
  'prakash-purab-guru-gobind-singh-ji': 'guru-gobind-singh-ji',
  'gurgaddi-purab-guru-gobind-singh-ji': 'guru-gobind-singh-ji',
  'joti-jot-purab-guru-gobind-singh-ji': 'guru-gobind-singh-ji',
  'guru-gobind-singh-ji-mata-jito-ji-marriage-guru-ka-lahore': 'guru-gobind-singh-ji',
  // The Khalsa, the Sahibzade and the Guru's family.
  'vaisakhi-khalsa-saajna-divas': 'panj-pyare',
  'bhai-daya-singh-ji': 'panj-pyare',
  'bhai-dharam-singh-ji': 'panj-pyare',
  'bhai-himmat-singh-ji': 'panj-pyare',
  'bhai-mohkam-singh-ji': 'panj-pyare',
  'bhai-sahib-singh-ji': 'panj-pyare',
  'guru-khalsa-panj-pyare-chamkaur-sahib': 'panj-pyare',
  'darbar-khalsa-dussehra': 'panj-pyare',
  'sahibzada-baba-ajit-singh-ji': 'four-sahibzaade',
  'sahibzada-baba-jujhar-singh-ji': 'four-sahibzaade',
  'sahibzada-baba-zorawar-singh-ji': 'four-sahibzaade',
  'sahibzada-baba-fateh-singh-ji': 'four-sahibzaade',
  'parivar-vichhora-sirsa-river': 'family-separation-sirsa-river',
  'leaving-anandpur-sahib-fort-1704': 'family-separation-sirsa-river',
  'saka-chamkaur-sahib': 'saka-chamkaur-sahib',
  'shaheedi-bhai-sangat-singh-ji': 'saka-chamkaur-sahib',
  'saka-sirhind-chhote-sahibzade-mata-gujri-ji': 'mata-gujri-ji',
  'mata-sahib-kaur-ji': 'mata-sahib-kaur-ji',
  'bhai-mardana-ji-akal-chalana': 'bhai-mardana-ji-rabab',
  // Places and days.
  'harmandir-sahib-foundation-stone': 'sri-harmandar-sahib',
  'bandi-chhor-divas': 'sri-harmandar-sahib',
  'baba-budha-ji': 'sri-harmandar-sahib',
  'shaheedi-baba-gurbakhsh-singh-ji': 'sri-harmandar-sahib',
  'sri-akal-takht-sahib-foundation-day': 'sri-akal-takht-sahib',
  'maghi-sri-muktsar-sahib-chali-mukte': 'sri-muktsar-sahib-jorh-mela',
  'basant-panchmi-sikh-history': 'basant-panchmi',
  'saka-nankana-sahib-1921': 'nankana-sahib',
  'nanakshahi-new-year-chet-sangrand': 'sikh-new-year',
  'sangrand': 'sangrand',
  // Sri Guru Granth Sahib Ji in the palki (owner, 2026-11-30).
  'pehla-prakash-purab-guru-granth-sahib-ji': 'guru-granth-sahib-ji',
  'gurta-gaddi-diwas-guru-granth-sahib-ji': 'guru-granth-sahib-ji',
  'masya': 'masya-night-harmandir-sahib',
  'puranmashi': 'puranmashi-night-harmandir-sahib',
  'shaheedi-saka-paonta-sahib': 'paonta-sahib',
  'sikh-dastaar-divas-world-turban-day': 'sikh-dastaar-divas',
  // The Shaheeds and the Panth's history.
  'shaheedi-baba-banda-singh-bahadur': 'banda-singh-bahadur',
  'victory-at-sirhind-chappar-chiri-1710': 'banda-singh-bahadur',
  'shaheedi-bhai-mati-das-sati-das-dyala-ji': 'shaheed-singh-rear-view',
  'shaheedi-bhai-jaita-ji-bhai-jivan-singh': 'shaheed-singh-rear-view',
  'shaheedi-purab-bhai-mani-singh-ji': 'shaheed-singh-rear-view',
  'bhai-taru-singh-ji': 'shaheed-singh-rear-view',
  'baba-deep-singh-ji': 'baba-deep-singh-ji',
  'shaheedi-bhai-subeg-singh-bhai-shahbaz-singh': 'shaheed-singh-rear-view',
  'wadda-ghallughara-kup-rohira': 'shaheed-singh-rear-view',
  'chhota-ghallughara-1746-kahnuwan': 'shaheed-singh-rear-view',
  'jassa-singh-ramgarhia': 'sikh-general-horseback-rear-view',
  'jassa-singh-ahluwalia': 'sikh-general-horseback-rear-view',
  'sardar-baghel-singh-delhi-1783': 'sikh-general-horseback-rear-view',
  // The 20th century: a place, never a portrait, for the June 1984 stories.
  'ghallughara-1984-akal-takht-sahib': 'sri-akal-takht-sahib',
  'sant-jarnail-singh-ji-khalsa-bhindranwale': 'sri-akal-takht-sahib',
  'sant-giani-kartar-singh-ji-bhindranwale': 'sri-akal-takht-sahib',
  'shaheedi-sant-harchand-singh-longowal': 'sri-akal-takht-sahib',
  'shaheedi-bhai-beant-singh': 'sri-akal-takht-sahib',
  'sgpc-foundation-day': 'sri-akal-takht-sahib',
  'shiromani-akali-dal-foundation-day': 'sri-akal-takht-sahib',
  'chabiyan-da-morcha-1922': 'sri-akal-takht-sahib',
  'morcha-guru-ka-bagh-1922': 'peaceful-morcha-jatha',
  'jaito-da-morcha-1923-1925': 'peaceful-morcha-jatha',
  'punjabi-suba-day': 'peaceful-morcha-jatha',
  'shaheedi-kartar-singh-sarabha': 'freedom-struggle',
  'shaheedi-udham-singh': 'freedom-struggle',
  'india-independence-day-sikh-contribution': 'freedom-struggle',
  'shaheedi-bhagat-singh': 'shaheed-bhagat-singh',
  'partition-1947-ardas-day': 'partition',
  // The Bhagats.
  'bhagat-kabir-ji': 'bhagat-kabir-ji',
  'bhagat-namdev-ji': 'bhagat-ji',
  'bhagat-ravidas-ji': 'bhagat-ji',
  'bhagat-dhanna-ji': 'bhagat-ji',
};

VicharPicture vicharPictureFor(LibraryEntry e) => switch (e.label) {
      'Masya' || 'Puranmashi' || 'Sangrand' => VicharPicture.night,
      'Gurgaddi' || 'Prakash Purab' when e.id.contains('granth') => VicharPicture.palki,
      'Prakash Purab' || 'Joti Jot' || 'Gurgaddi' => VicharPicture.guruLight,
      'Shaheedi' || 'Day in history' => VicharPicture.shaheed,
      _ => VicharPicture.dawn,
    };
